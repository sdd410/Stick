package com.th3on3guy.stick

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.Intent
import android.os.Bundle
import android.util.TypedValue
import android.view.Gravity
import android.widget.Button
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import es.antonborri.home_widget.HomeWidgetPlugin

/**
 * Picks the habit a new widget shows. Lists the payload's habits; a pick
 * stores `widget_<appWidgetId>` and finishes with RESULT_OK. With one habit
 * (or none, or no Pro) it finishes right away and the widget shows the
 * default.
 */
class StickWidgetConfigureActivity : Activity() {
    private var appWidgetId = AppWidgetManager.INVALID_APPWIDGET_ID

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Backing out cancels adding the widget.
        setResult(RESULT_CANCELED)
        appWidgetId = intent?.extras?.getInt(
            AppWidgetManager.EXTRA_APPWIDGET_ID,
            AppWidgetManager.INVALID_APPWIDGET_ID,
        ) ?: AppWidgetManager.INVALID_APPWIDGET_ID
        if (appWidgetId == AppWidgetManager.INVALID_APPWIDGET_ID) {
            finish()
            return
        }
        val payload = StickWidgetProvider.payload(HomeWidgetPlugin.getData(this))
        val habits = payload?.optJSONArray("habits")
        val pro = payload?.optBoolean("pro", false) ?: false
        if (!pro || habits == null || habits.length() == 0) {
            done(null)
            return
        }
        if (habits.length() == 1) {
            done(habits.optJSONObject(0)?.optInt("id"))
            return
        }
        val pad = dp(16)
        val list = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(pad, pad, pad, pad)
        }
        list.addView(TextView(this).apply {
            setText(R.string.widget_pick_title)
            setTextColor(getColor(R.color.stick_widget_text))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 20f)
            setPadding(0, 0, 0, pad)
        })
        for (i in 0 until habits.length()) {
            val h = habits.optJSONObject(i) ?: continue
            list.addView(Button(this).apply {
                text = "${h.optString("emoji")}  ${h.optString("name")}  ·  ${h.optString("label")}"
                isAllCaps = false
                gravity = Gravity.START or Gravity.CENTER_VERTICAL
                setTextSize(TypedValue.COMPLEX_UNIT_SP, 17f)
                setOnClickListener { done(h.optInt("id")) }
            })
        }
        setContentView(ScrollView(this).apply {
            setBackgroundColor(getColor(R.color.stick_background))
            addView(list)
        })
    }

    private fun done(habitId: Int?) {
        if (habitId != null) {
            HomeWidgetPlugin.getData(this).edit()
                .putInt(StickWidgetProvider.habitKey(appWidgetId), habitId)
                .apply()
        }
        StickWidgetProvider.update(this, appWidgetId)
        setResult(
            RESULT_OK,
            Intent().putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId),
        )
        finish()
    }

    private fun dp(v: Int) = TypedValue.applyDimension(
        TypedValue.COMPLEX_UNIT_DIP,
        v.toFloat(),
        resources.displayMetrics,
    ).toInt()
}
