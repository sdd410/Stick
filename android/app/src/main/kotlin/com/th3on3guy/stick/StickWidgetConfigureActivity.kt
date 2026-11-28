package com.th3on3guy.stick

import android.app.Activity
import android.appwidget.AppWidgetManager
import android.content.Intent
import android.graphics.Typeface
import android.os.Build
import android.os.Bundle
import android.text.SpannableString
import android.text.Spanned
import android.text.style.ForegroundColorSpan
import android.util.TypedValue
import android.view.Gravity
import android.view.View
import android.view.ViewGroup
import android.view.WindowInsets
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import es.antonborri.home_widget.HomeWidgetPlugin
import org.json.JSONObject

/**
 * "Which habit should this widget show?", shared by all five designs: a
 * 2-column grid of habit tiles, then "Add widget". A pick stores
 * `widget_<appWidgetId>` and finishes with RESULT_OK; Cancel or back
 * finishes RESULT_CANCELED. With one habit (or none, or no Pro) it finishes
 * right away and the widget shows the default.
 */
class StickWidgetConfigureActivity : Activity() {
    private var appWidgetId = AppWidgetManager.INVALID_APPWIDGET_ID
    private var picked: Int? = null
    private val tiles = mutableListOf<Pair<View, Int>>()
    private lateinit var add: TextView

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
        val payload = StickWidgets.payload(HomeWidgetPlugin.getData(this))
        val array = payload?.optJSONArray("habits")
        val pro = payload?.optBoolean("pro", false) ?: false
        val habits = buildList {
            if (array != null) {
                for (i in 0 until array.length()) array.optJSONObject(i)?.let(::add)
            }
        }
        if (!pro || habits.isEmpty()) {
            done(null)
            return
        }
        if (habits.size == 1) {
            done(habits[0].optInt("id"))
            return
        }
        setContentView(build(habits))
        select(habits[0].optInt("id"))
    }

    private fun build(habits: List<JSONObject>): View {
        val archivo = archivo()
        val side = dp(18)
        val grid = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(side, dp(18), side, dp(12))
        }
        grid.addView(TextView(this).apply {
            text = "S."
            typeface = archivo
            gravity = Gravity.CENTER
            setTextColor(getColor(R.color.stick_background))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 15f)
            setBackgroundResource(R.drawable.widget_tile_big)
            layoutParams = LinearLayout.LayoutParams(dp(36), dp(36))
        })
        val title = getString(R.string.widget_pick_title)
        val word = getString(R.string.widget_pick_highlight)
        val at = title.lastIndexOf(word)
        grid.addView(TextView(this).apply {
            text = SpannableString(title).also {
                if (at >= 0) {
                    it.setSpan(
                        ForegroundColorSpan(getColor(R.color.stick_lime)),
                        at,
                        at + word.length,
                        Spanned.SPAN_EXCLUSIVE_EXCLUSIVE,
                    )
                }
            }
            typeface = archivo
            setTextColor(getColor(R.color.stick_widget_text))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 24f)
            setLineSpacing(0f, 1.1f)
            setPadding(0, dp(16), 0, dp(6))
        })
        grid.addView(TextView(this).apply {
            setText(R.string.widget_pick_sub)
            setTextColor(getColor(R.color.stick_grey))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 14f)
            setPadding(0, 0, 0, dp(20))
        })
        for (row in habits.chunked(2)) {
            val line = LinearLayout(this).apply {
                orientation = LinearLayout.HORIZONTAL
                layoutParams = LinearLayout.LayoutParams(
                    ViewGroup.LayoutParams.MATCH_PARENT,
                    ViewGroup.LayoutParams.WRAP_CONTENT,
                ).apply { bottomMargin = dp(10) }
            }
            row.forEachIndexed { i, h ->
                line.addView(tile(h, archivo).apply {
                    layoutParams = LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f)
                        .apply { if (i == 1) marginStart = dp(10) }
                })
            }
            // Odd count: an empty half keeps the last tile at half width.
            if (row.size == 1) {
                line.addView(View(this).apply {
                    layoutParams = LinearLayout.LayoutParams(0, 1, 1f).apply { marginStart = dp(10) }
                })
            }
            grid.addView(line)
        }

        val scroll = ScrollView(this).apply {
            addView(grid)
            layoutParams = LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f)
        }
        val cancel = TextView(this).apply {
            setText(R.string.widget_pick_cancel)
            gravity = Gravity.CENTER
            setTextColor(getColor(R.color.stick_grey))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 14f)
            typeface = Typeface.DEFAULT_BOLD
            minHeight = dp(44)
            isClickable = true
            isFocusable = true
            setOnClickListener { finish() }
            layoutParams = LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT,
                ViewGroup.LayoutParams.WRAP_CONTENT,
            )
        }
        add = TextView(this).apply {
            setText(R.string.widget_pick_add)
            gravity = Gravity.CENTER
            setTextColor(getColor(R.color.stick_background))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 16f)
            typeface = Typeface.DEFAULT_BOLD
            setBackgroundResource(R.drawable.config_button)
            isClickable = true
            isFocusable = true
            isEnabled = false
            setOnClickListener { picked?.let(::done) }
            layoutParams = LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, dp(52))
                .apply {
                    marginStart = side
                    marginEnd = side
                    bottomMargin = dp(16)
                }
        }
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setBackgroundColor(getColor(R.color.stick_background))
            addView(scroll)
            addView(cancel)
            addView(add)
        }
        // Edge-to-edge (forced on Android 15+): keep the title below the
        // status bar and cutout, and the button above the nav bar.
        root.setOnApplyWindowInsetsListener { v, insets ->
            val (top, bottom) = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                val bars = insets.getInsets(
                    WindowInsets.Type.systemBars() or WindowInsets.Type.displayCutout(),
                )
                bars.top to bars.bottom
            } else {
                @Suppress("DEPRECATION")
                insets.systemWindowInsetTop to insets.systemWindowInsetBottom
            }
            v.setPadding(0, top, 0, bottom)
            insets
        }
        return root
    }

    private fun tile(h: JSONObject, archivo: Typeface): View {
        val id = h.optInt("id")
        val pad = dp(14)
        val tile = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(pad, pad, pad, pad)
            setBackgroundResource(R.drawable.config_tile)
            isClickable = true
            isFocusable = true
            contentDescription = "${h.optString("name")}, ${h.optString("label")}"
            setOnClickListener { select(id) }
        }
        tile.addView(TextView(this).apply {
            text = h.optString("emoji")
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 28f)
        })
        tile.addView(TextView(this).apply {
            text = h.optString("name")
            setTextColor(getColor(R.color.stick_widget_text))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 15f)
            typeface = Typeface.DEFAULT_BOLD
            maxLines = 1
            ellipsize = android.text.TextUtils.TruncateAt.END
            setPadding(0, dp(8), 0, 0)
        })
        tile.addView(TextView(this).apply {
            text = h.optString("label")
            typeface = archivo
            setTextColor(getColor(R.color.stick_lime))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 20f)
            setPadding(0, dp(2), 0, 0)
        })
        tiles.add(tile to id)
        return tile
    }

    private fun select(id: Int) {
        picked = id
        for ((v, tileId) in tiles) v.isSelected = tileId == id
        add.isEnabled = true
    }

    private fun archivo(): Typeface = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
        try {
            resources.getFont(R.font.archivo_black)
        } catch (e: Exception) {
            Typeface.DEFAULT_BOLD
        }
    } else {
        Typeface.DEFAULT_BOLD
    }

    private fun done(habitId: Int?) {
        if (habitId != null) {
            HomeWidgetPlugin.getData(this).edit()
                .putInt(StickWidgets.habitKey(appWidgetId), habitId)
                .apply()
        }
        StickWidgets.update(this, appWidgetId)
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
