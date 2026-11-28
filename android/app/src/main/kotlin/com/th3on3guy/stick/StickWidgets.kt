package com.th3on3guy.stick

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.content.res.Configuration
import android.graphics.Typeface
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.text.SpannableString
import android.text.Spanned
import android.text.style.ForegroundColorSpan
import android.text.style.StyleSpan
import android.util.SizeF
import android.view.Gravity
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

    /** Below Android 12, resizing picks the growth tier here (12+ uses sized RemoteViews). */
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) {
        super.onAppWidgetOptionsChanged(context, appWidgetManager, appWidgetId, newOptions)
        appWidgetManager.updateAppWidget(
            appWidgetId,
            StickWidgets.render(context, appWidgetId, HomeWidgetPlugin.getData(context), design),
        )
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
    private const val LINE_WHITE = 0xE6FFFFFF.toInt()
    private const val LINE_DARK = 0xE60B0B12.toInt()
    private const val CAPTION_WHITE = 0x8CFFFFFF.toInt()
    private const val CAPTION_DARK = 0x8C0B0B12.toInt()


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
            return locked(context, appWidgetId)
        }
        val habit = habitFor(data, prefs, appWidgetId)
            ?: return RemoteViews(context.packageName, R.layout.widget_message)
                .also { tap(context, it, "stick://open") }

        val done = !habit.isNull("doneDay") && habit.optString("doneDay") == todayKey()
        val line = lineFor(data)
        val t = growthOf(design)
        // Extra blocks under (or inside) the design when it is stretched:
        // line first, then this week's circles and the milestone bar. A
        // design never repeats what it already shows.
        fun build(dots: Dots?, bar: Boolean, withLine: Boolean): RemoteViews {
            val v = bind(context, design.layout, design, habit, done)
            // The launcher re-applies these on resize; start empty each time
            // so blocks never pile up.
            v.removeAllViews(R.id.widget_extras)
            if (withLine && line != null) v.addView(R.id.widget_extras, lineBlock(context, line, done))
            if (dots != null) v.addView(R.id.widget_extras, weekBlock(context, habit, done, dots))
            if (bar) v.addView(R.id.widget_extras, barBlock(context, habit, done))
            // Designs centred at their base size move to the top once they
            // grow, so the blocks sit right under them and the spare room
            // collects below (Card and Big keep a flexible gap above the hero).
            // Set both ways every time: the launcher re-applies onto the
            // existing view when the size changes.
            val grown = (withLine && line != null) || dots != null || bar
            when (design) {
                Design.COMPACT, Design.WEEK -> v.setInt(
                    R.id.widget_root,
                    "setGravity",
                    if (grown) Gravity.TOP or Gravity.START else Gravity.CENTER_VERTICAL or Gravity.START,
                )
                Design.RING -> {
                    v.setInt(
                        R.id.widget_root,
                        "setGravity",
                        if (grown) Gravity.TOP or Gravity.CENTER_HORIZONTAL else Gravity.CENTER,
                    )
                    // Slim at the base so a short 2x2 never clips the ring;
                    // roomier once grown.
                    val side = px(context, 16)
                    val edge = px(context, if (grown) 14 else 6)
                    v.setViewPadding(R.id.widget_root, side, edge, side, edge)
                }
                else -> {}
            }
            return v
        }
        val base = build(null, false, false)
        val lineOnly = build(null, false, true)
        val fullDots = if (t.week) Dots.NORMAL else null
        val full = build(fullDots, t.bar, true)
        val fullSmall = if (t.week) build(Dots.SMALL, t.bar, true) else full
        val fullNoDots = if (t.week) build(null, t.bar, true) else full

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            // The launcher picks the closest size that fits.
            val sizes = linkedMapOf(
                SizeF(0f, 0f) to base,
                SizeF(0f, t.line) to lineOnly,
                SizeF(0f, t.full) to fullNoDots,
            )
            if (t.week) {
                sizes[SizeF(WEEK_SMALL_MIN_WIDTH_DP, t.full)] = fullSmall
                sizes[SizeF(WEEK_MIN_WIDTH_DP, t.full)] = full
            }
            return RemoteViews(sizes)
        }
        val (w, h) = sizeDp(context, appWidgetId)
        return when {
            h >= t.full && (!t.week || w >= WEEK_MIN_WIDTH_DP) -> full
            h >= t.full && w >= WEEK_SMALL_MIN_WIDTH_DP -> fullSmall
            h >= t.full -> fullNoDots
            h >= t.line -> lineOnly
            else -> base
        }
    }

    /**
     * The free-user widget: tile and text, centred both ways. Short and
     * narrow (2x1) stacks a small tile over two short lines; short and wide
     * keeps tile and text side by side on one line; tall (2x2 and up) stacks
     * a big tile over larger text. The Pro line breaks only between "Stick
     * Pro" and "Tap to unlock", never inside a phrase.
     */
    private fun locked(context: Context, appWidgetId: Int): RemoteViews {
        fun make(layout: Int, oneLine: Boolean): RemoteViews {
            val v = RemoteViews(context.packageName, layout)
            v.setTextViewText(R.id.widget_locked_line2, lockedLine2(context, oneLine))
            tap(context, v, "stick://pro")
            return v
        }
        val mini = make(R.layout.widget_locked_mini, false)
        val row = make(R.layout.widget_locked, true)
        val stack = make(R.layout.widget_locked_stack, false)
        val stackWide = make(R.layout.widget_locked_stack, true)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            // The launcher picks the largest entry that fits.
            return RemoteViews(
                linkedMapOf(
                    SizeF(1f, 1f) to mini,
                    SizeF(LOCKED_ROW_DP, 1f) to row,
                    SizeF(1f, LOCKED_TALL_DP) to stack,
                    SizeF(LOCKED_ONE_LINE_DP, LOCKED_TALL_DP) to stackWide,
                ),
            )
        }
        val (w, h) = sizeDp(context, appWidgetId)
        return when {
            h >= LOCKED_TALL_DP && w >= LOCKED_ONE_LINE_DP -> stackWide
            h >= LOCKED_TALL_DP -> stack
            w >= LOCKED_ROW_DP -> row
            else -> mini
        }
    }

    /** "Stick Pro" lime, then "Tap to unlock" white: after " · " or on a new line. */
    private fun lockedLine2(context: Context, oneLine: Boolean): CharSequence {
        val pro = context.getString(R.string.widget_locked_pro)
        val rest = context.getString(R.string.widget_locked_rest)
        val text = if (oneLine) "$pro \u00B7 $rest" else "$pro\n$rest"
        val out = SpannableString(text)
        out.setSpan(ForegroundColorSpan(LIME), 0, pro.length, Spanned.SPAN_EXCLUSIVE_EXCLUSIVE)
        return out
    }

    /**
     * Width from which a short locked widget goes side by side (tile 34dp +
     * both lines at 13sp need ~230dp), width from which the "Stick Pro ·
     * Tap to unlock" line fits on one line in the stack (14sp, ~152dp text
     * plus padding), and the height from which it stacks big.
     */
    private const val LOCKED_ROW_DP = 250f
    private const val LOCKED_ONE_LINE_DP = 180f
    private const val LOCKED_TALL_DP = 170f

    private enum class Dots(val layout: Int) {
        NORMAL(R.layout.widget_block_week),
        SMALL(R.layout.widget_block_week_small),
    }

    /**
     * Heights (dp) from which a design adds the line ([line]) and then the
     * rest ([full]), and which of the week ([week]) and bar ([bar]) blocks
     * it may add. Each stage takes one more launcher row on a Pixel-size
     * launcher (rows ~126dp: 1 row 126, 2 rows 252, 3 rows 385, 4 rows
     * 500dp), and each is well above the design's content plus its blocks
     * (line ~90dp with up to 3 lines, week ~50dp, bar ~40dp), so nothing
     * clips on launchers with smaller rows either.
     */
    private class Growth(val line: Float, val full: Float, val week: Boolean, val bar: Boolean)

    private fun growthOf(design: Design) = when (design) {
        // 1-row designs: line at 2 rows, the rest at 3 rows.
        Design.COMPACT -> Growth(line = 200f, full = 330f, week = true, bar = true)
        Design.WEEK -> Growth(line = 200f, full = 330f, week = false, bar = true)
        // 2-row designs: line at 3 rows, the rest at 4 rows.
        Design.BIG -> Growth(line = 300f, full = 440f, week = true, bar = true)
        Design.RING -> Growth(line = 300f, full = 440f, week = true, bar = false)
        Design.CARD -> Growth(line = 300f, full = 440f, week = true, bar = true)
    }


    /** Widths from which the 24dp and the 16dp week circles fit. */
    private const val WEEK_MIN_WIDTH_DP = 232f
    private const val WEEK_SMALL_MIN_WIDTH_DP = 190f

    /** Width and height in dp (portrait: min width, max height). */
    private fun sizeDp(context: Context, appWidgetId: Int): Pair<Float, Float> {
        val o = AppWidgetManager.getInstance(context).getAppWidgetOptions(appWidgetId)
        val portrait = context.resources.configuration.orientation ==
            Configuration.ORIENTATION_PORTRAIT
        val w = o.getInt(
            if (portrait) AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH else AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH,
            0,
        )
        val h = o.getInt(
            if (portrait) AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT else AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT,
            0,
        )
        return w.toFloat() to h.toFloat()
    }

    private fun px(context: Context, dp: Int) =
        (dp * context.resources.displayMetrics.density).toInt()

    private fun lineBlock(context: Context, line: String, done: Boolean): RemoteViews {
        val v = RemoteViews(context.packageName, R.layout.widget_block_line)
        v.setTextViewText(R.id.widget_line, "\u201C$line\u201D")
        v.setTextColor(R.id.widget_line, if (done) LINE_DARK else LINE_WHITE)
        v.setTextColor(R.id.widget_line_caption, if (done) CAPTION_DARK else CAPTION_WHITE)
        return v
    }

    private fun weekBlock(context: Context, habit: JSONObject, done: Boolean, dots: Dots): RemoteViews {
        val v = RemoteViews(context.packageName, dots.layout)
        week(v, habit, done)
        return v
    }

    private fun barBlock(context: Context, habit: JSONObject, done: Boolean): RemoteViews {
        val v = RemoteViews(context.packageName, R.layout.widget_block_bar)
        val day = habit.optInt("day", 1)
        val next = habit.optInt("next", 7).coerceAtLeast(1)
        v.setViewVisibility(R.id.widget_bar_dark, if (done) View.GONE else View.VISIBLE)
        v.setViewVisibility(R.id.widget_bar_lime, if (done) View.VISIBLE else View.GONE)
        v.setProgressBar(if (done) R.id.widget_bar_lime else R.id.widget_bar_dark, next, day.coerceIn(0, next), false)
        v.setTextViewText(R.id.widget_ms_of, "$day of $next")
        v.setTextViewText(R.id.widget_ms_left, "${next - day} to go")
        val muted = if (done) DARK_MUTED else WHITE_MUTED
        v.setTextColor(R.id.widget_ms_of, muted)
        v.setTextColor(R.id.widget_ms_left, muted)
        return v
    }

    /** The daily line for the widget's own today (3 am rule), else null. */
    private fun lineFor(data: JSONObject?): String? {
        val lines = data?.optJSONObject("lines") ?: return null
        val key = todayKey()
        if (!lines.has(key) || lines.isNull(key)) return null
        return lines.optString(key).takeIf { it.isNotBlank() }
    }

    private fun bind(
        context: Context,
        layout: Int,
        design: Design,
        habit: JSONObject,
        done: Boolean,
    ): RemoteViews {
        val views = RemoteViews(context.packageName, layout)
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
