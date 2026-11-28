package com.th3on3guy.stick

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Typeface
import android.net.Uri
import android.text.SpannableString
import android.text.Spanned
import android.text.style.ForegroundColorSpan
import android.text.style.StyleSpan
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider
import java.util.Calendar
import java.util.Locale
import org.json.JSONObject

/** The five widget designs; each has its own provider and layout. */
enum class Design(val layout: Int) {
    COMPACT(R.layout.widget_compact),
    BIG(R.layout.widget_big),
    WEEK(R.layout.widget_week),
    RING(R.layout.widget_ring),
    CARD(R.layout.widget_card),
}

/** Draws one design from the shared payload (see [StickWidgets]). */
abstract class StickDesignProvider(private val design: Design) : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        for (id in appWidgetIds) {
            appWidgetManager.updateAppWidget(
                id,
                StickWidgets.render(context, id, widgetData, design),
            )
        }
    }

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        super.onDeleted(context, appWidgetIds)
        val edit = HomeWidgetPlugin.getData(context).edit()
        for (id in appWidgetIds) edit.remove(StickWidgets.habitKey(id))
        edit.apply()
    }
}

/**
 * The app saves a JSON payload under `stick` in the HomeWidget prefs:
 * `{pro, habits: [{id, emoji, name, label, day, next, doneDay, checkIns}]}`.
 * Each widget shows the habit stored under `widget_<appWidgetId>` (set by
 * [StickWidgetConfigureActivity]), else the first one. "Done today" and the
 * week are worked out here against [todayKey], so they turn over at 3 am
 * without the app.
 */
object StickWidgets {
    const val DATA_KEY = "stick"

    private const val DARK = 0xFF0B0B12.toInt()
    private const val LIME = 0xFFC6FF3D.toInt()
    private const val WHITE = 0xFFFFFFFF.toInt()
    private const val WHITE_MUTED = 0xBFFFFFFF.toInt()
    private const val DARK_MUTED = 0xBF0B0B12.toInt()

    fun habitKey(appWidgetId: Int) = "widget_$appWidgetId"

    /** Parsed payload, or null when the app hasn't saved one yet. */
    fun payload(prefs: SharedPreferences): JSONObject? = try {
        prefs.getString(DATA_KEY, null)?.let { JSONObject(it) }
    } catch (e: Exception) {
        null
    }

    /** Today: days start at 3 am local, as in the app. */
    private fun today(): Calendar {
        val c = Calendar.getInstance()
        if (c.get(Calendar.HOUR_OF_DAY) < 3) c.add(Calendar.DAY_OF_MONTH, -1)
        return c
    }

    private fun key(c: Calendar) = String.format(
        Locale.US,
        "%04d-%02d-%02d",
        c.get(Calendar.YEAR),
        c.get(Calendar.MONTH) + 1,
        c.get(Calendar.DAY_OF_MONTH),
    )

    fun todayKey(): String = key(today())

    /** The design a placed widget uses, from its provider class. */
    fun designOf(context: Context, appWidgetId: Int): Design {
        val cls = AppWidgetManager.getInstance(context)
            .getAppWidgetInfo(appWidgetId)?.provider?.className
        return when (cls) {
            StickBigWidgetProvider::class.java.name -> Design.BIG
            StickWeekWidgetProvider::class.java.name -> Design.WEEK
            StickRingWidgetProvider::class.java.name -> Design.RING
            StickCardWidgetProvider::class.java.name -> Design.CARD
            else -> Design.COMPACT
        }
    }

    /** Redraws one widget right away (after the configure screen). */
    fun update(context: Context, appWidgetId: Int) {
        val views = render(
            context,
            appWidgetId,
            HomeWidgetPlugin.getData(context),
            designOf(context, appWidgetId),
        )
        AppWidgetManager.getInstance(context).updateAppWidget(appWidgetId, views)
    }

    fun render(
        context: Context,
        appWidgetId: Int,
        prefs: SharedPreferences,
        design: Design,
    ): RemoteViews {
        val data = payload(prefs)
        if (data != null && !data.optBoolean("pro", false)) {
            return RemoteViews(context.packageName, R.layout.widget_locked)
                .also { tap(context, it, "stick://pro") }
        }
        val habit = habitFor(data, prefs, appWidgetId)
            ?: return RemoteViews(context.packageName, R.layout.widget_message)
                .also { tap(context, it, "stick://open") }

        val views = RemoteViews(context.packageName, design.layout)
        val done = !habit.isNull("doneDay") && habit.optString("doneDay") == todayKey()
        val emoji = habit.optString("emoji")
        val name = habit.optString("name")
        val label = habit.optString("label")
        val day = habit.optInt("day", 1)
        val text = if (done) DARK else WHITE
        val accent = if (done) DARK else LIME
        val muted = if (done) DARK_MUTED else WHITE_MUTED
        val status = context.getString(if (done) R.string.widget_done else R.string.widget_not_yet)

        views.setInt(
            R.id.widget_root,
            "setBackgroundResource",
            if (done) R.drawable.widget_bg_lime else R.drawable.widget_bg_dark,
        )
        if (design == Design.BIG || design == Design.CARD) {
            views.setInt(
                R.id.widget_tile,
                "setBackgroundResource",
                if (done) R.drawable.widget_tile_dark else R.drawable.widget_tile_lime,
            )
            views.setTextColor(R.id.widget_tile, if (done) LIME else DARK)
        }
        when (design) {
            Design.COMPACT -> {
                views.setTextViewText(R.id.widget_emoji, emoji)
                views.setTextViewText(R.id.widget_label, label)
                views.setTextColor(R.id.widget_label, text)
                views.setTextViewText(R.id.widget_status, "$name · $status")
                views.setTextColor(R.id.widget_status, muted)
            }
            Design.BIG -> {
                views.setTextViewText(R.id.widget_emoji, emoji)
                views.setTextViewText(R.id.widget_number, day.toString())
                views.setTextColor(R.id.widget_number, accent)
                views.setTextViewText(R.id.widget_status, nameAndStatus(name, status, text, muted))
            }
            Design.WEEK -> {
                views.setTextViewText(R.id.widget_label, label)
                views.setTextColor(R.id.widget_label, accent)
                views.setTextViewText(R.id.widget_name, "$emoji $name")
                views.setTextColor(R.id.widget_name, text)
                week(views, habit, done)
            }
            Design.RING -> {
                val next = habit.optInt("next", 7).coerceAtLeast(1)
                views.setViewVisibility(R.id.widget_ring_dark, if (done) View.GONE else View.VISIBLE)
                views.setViewVisibility(R.id.widget_ring_lime, if (done) View.VISIBLE else View.GONE)
                val ring = if (done) R.id.widget_ring_lime else R.id.widget_ring_dark
                views.setProgressBar(ring, next, day.coerceIn(0, next), false)
                views.setTextViewText(R.id.widget_number, day.toString())
                views.setTextColor(R.id.widget_number, text)
                views.setTextViewText(
                    R.id.widget_status,
                    if (done) "$emoji $status" else "$emoji ${next - day} to $next",
                )
                views.setTextColor(R.id.widget_status, muted)
            }
            Design.CARD -> {
                views.setTextViewText(R.id.widget_name, "$emoji $name")
                views.setTextColor(R.id.widget_name, text)
                views.setTextViewText(R.id.widget_label, label)
                views.setTextColor(R.id.widget_label, accent)
                views.setTextViewText(
                    R.id.widget_pill,
                    context.getString(if (done) R.string.widget_done_pill else R.string.widget_check_in),
                )
                views.setInt(
                    R.id.widget_pill,
                    "setBackgroundResource",
                    if (done) R.drawable.widget_pill_dark else R.drawable.widget_pill_lime,
                )
                views.setTextColor(R.id.widget_pill, if (done) LIME else DARK)
            }
        }
        val id = habit.optInt("id")
        tap(context, views, if (design == Design.CARD) "stick://home?habit=$id" else "stick://open")
        return views
    }

    /** The widget's habit, the first one when none was picked, else null. */
    private fun habitFor(data: JSONObject?, prefs: SharedPreferences, appWidgetId: Int): JSONObject? {
        val habits = data?.optJSONArray("habits") ?: return null
        val wanted = if (prefs.contains(habitKey(appWidgetId))) {
            prefs.getInt(habitKey(appWidgetId), -1)
        } else {
            null
        }
        for (i in 0 until habits.length()) {
            val h = habits.optJSONObject(i) ?: continue
            if (wanted == null || h.optInt("id") == wanted) return h
        }
        return null
    }

    private fun nameAndStatus(name: String, status: String, text: Int, muted: Int): CharSequence {
        val s = SpannableString("$name · $status")
        s.setSpan(ForegroundColorSpan(text), 0, name.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        s.setSpan(StyleSpan(Typeface.BOLD), 0, name.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        s.setSpan(ForegroundColorSpan(muted), name.length, s.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        return s
    }

    private val dotIds = intArrayOf(
        R.id.widget_week_dot_0, R.id.widget_week_dot_1, R.id.widget_week_dot_2,
        R.id.widget_week_dot_3, R.id.widget_week_dot_4, R.id.widget_week_dot_5,
        R.id.widget_week_dot_6,
    )
    private val letterIds = intArrayOf(
        R.id.widget_week_letter_0, R.id.widget_week_letter_1, R.id.widget_week_letter_2,
        R.id.widget_week_letter_3, R.id.widget_week_letter_4, R.id.widget_week_letter_5,
        R.id.widget_week_letter_6,
    )

    /** Mon-Sun of this week: checked-in days filled, today dashed until done. */
    private fun week(views: RemoteViews, habit: JSONObject, done: Boolean) {
        val checked = HashSet<String>()
        habit.optJSONArray("checkIns")?.let { a ->
            for (i in 0 until a.length()) checked.add(a.optString(i))
        }
        val today = today()
        val todayKey = key(today)
        // Calendar: SUNDAY = 1 ... SATURDAY = 7; Monday is index 0 here.
        val fromMonday = (today.get(Calendar.DAY_OF_WEEK) + 5) % 7
        val c = today.clone() as Calendar
        c.add(Calendar.DAY_OF_MONTH, -fromMonday)
        for (i in 0 until 7) {
            val k = key(c)
            val ok = k in checked || (k == todayKey && done)
            val dot = when {
                done && ok -> R.drawable.widget_dot_ok_lime
                done -> R.drawable.widget_dot_empty_lime
                ok -> R.drawable.widget_dot_ok_dark
                k == todayKey -> R.drawable.widget_dot_now_dark
                else -> R.drawable.widget_dot_empty_dark
            }
            views.setImageViewResource(dotIds[i], dot)
            views.setTextColor(letterIds[i], if (done) DARK_MUTED else WHITE_MUTED)
            c.add(Calendar.DAY_OF_MONTH, 1)
        }
    }

    private fun tap(context: Context, views: RemoteViews, uri: String) {
        views.setOnClickPendingIntent(
            R.id.widget_root,
            HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, Uri.parse(uri)),
        )
    }
}
