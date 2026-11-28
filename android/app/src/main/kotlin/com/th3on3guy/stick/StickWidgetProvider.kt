package com.th3on3guy.stick

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider
import java.util.Calendar
import java.util.Locale
import org.json.JSONObject

/**
 * The home-screen widget. The app saves a JSON payload under `stick` in the
 * HomeWidget prefs: `{pro, habits: [{id, emoji, name, label, doneDay}]}`.
 * Each widget shows the habit stored under `widget_<appWidgetId>` (set by
 * [StickWidgetConfigureActivity]), else the first one.
 */
class StickWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        for (id in appWidgetIds) {
            appWidgetManager.updateAppWidget(id, render(context, id, widgetData))
        }
    }

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        super.onDeleted(context, appWidgetIds)
        val edit = HomeWidgetPlugin.getData(context).edit()
        for (id in appWidgetIds) edit.remove(habitKey(id))
        edit.apply()
    }

    companion object {
        const val DATA_KEY = "stick"

        fun habitKey(appWidgetId: Int) = "widget_$appWidgetId"

        /** Parsed payload, or null when the app hasn't saved one yet. */
        fun payload(prefs: SharedPreferences): JSONObject? = try {
            prefs.getString(DATA_KEY, null)?.let { JSONObject(it) }
        } catch (e: Exception) {
            null
        }

        /** Today's day key: days start at 3 am local, as in the app. */
        fun todayKey(): String {
            val c = Calendar.getInstance()
            if (c.get(Calendar.HOUR_OF_DAY) < 3) c.add(Calendar.DAY_OF_MONTH, -1)
            return String.format(
                Locale.US,
                "%04d-%02d-%02d",
                c.get(Calendar.YEAR),
                c.get(Calendar.MONTH) + 1,
                c.get(Calendar.DAY_OF_MONTH),
            )
        }

        /** Redraws one widget right away (after the configure screen). */
        fun update(context: Context, appWidgetId: Int) {
            val views = render(context, appWidgetId, HomeWidgetPlugin.getData(context))
            AppWidgetManager.getInstance(context).updateAppWidget(appWidgetId, views)
        }

        fun render(context: Context, appWidgetId: Int, prefs: SharedPreferences): RemoteViews {
            val views = RemoteViews(context.packageName, R.layout.stick_widget)
            val data = payload(prefs)
            val pro = data?.optBoolean("pro", false) ?: false
            if (data != null && !pro) {
                message(context, views, R.string.widget_unlock, "stick://pro")
                return views
            }
            val habits = data?.optJSONArray("habits")
            val wanted = if (prefs.contains(habitKey(appWidgetId))) {
                prefs.getInt(habitKey(appWidgetId), -1)
            } else {
                null
            }
            var habit: JSONObject? = null
            if (habits != null) {
                for (i in 0 until habits.length()) {
                    val h = habits.optJSONObject(i) ?: continue
                    if (wanted == null || h.optInt("id") == wanted) {
                        habit = h
                        break
                    }
                }
            }
            if (habit == null) {
                // Archived, deleted, read-only or no payload yet.
                message(context, views, R.string.widget_open, "stick://open")
                return views
            }
            val done = !habit.isNull("doneDay") && habit.optString("doneDay") == todayKey()
            views.setViewVisibility(R.id.widget_habit, View.VISIBLE)
            views.setViewVisibility(R.id.widget_message, View.GONE)
            views.setTextViewText(R.id.widget_emoji, habit.optString("emoji"))
            views.setTextViewText(R.id.widget_label, habit.optString("label"))
            views.setTextViewText(R.id.widget_name, habit.optString("name"))
            views.setInt(
                R.id.widget_root,
                "setBackgroundResource",
                if (done) R.drawable.widget_bg_lime else R.drawable.widget_bg_dark,
            )
            val text = context.getColor(if (done) R.color.stick_background else R.color.stick_widget_text)
            val muted = context.getColor(if (done) R.color.stick_background else R.color.stick_widget_muted)
            views.setTextColor(R.id.widget_label, text)
            views.setTextColor(R.id.widget_name, muted)
            tap(context, views, "stick://open")
            return views
        }

        private fun message(context: Context, views: RemoteViews, text: Int, uri: String) {
            views.setViewVisibility(R.id.widget_habit, View.GONE)
            views.setViewVisibility(R.id.widget_message, View.VISIBLE)
            views.setTextViewText(R.id.widget_message, context.getString(text))
            views.setInt(R.id.widget_root, "setBackgroundResource", R.drawable.widget_bg_dark)
            tap(context, views, uri)
        }

        private fun tap(context: Context, views: RemoteViews, uri: String) {
            views.setOnClickPendingIntent(
                R.id.widget_root,
                HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse(uri),
                ),
            )
        }
    }
}
