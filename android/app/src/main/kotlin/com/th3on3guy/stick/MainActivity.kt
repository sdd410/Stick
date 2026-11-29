package com.th3on3guy.stick

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.graphics.Region
import android.graphics.drawable.AdaptiveIconDrawable
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.sin

class MainActivity : FlutterActivity() {
    companion object {
        private const val SAVE_IMAGE_REQUEST = 4114
    }

    // Before Android 12 there is no system splash to wait for.
    private var splashGone = Build.VERSION.SDK_INT < Build.VERSION_CODES.S
    private var channel: MethodChannel? = null

    // A "Save image" waiting for the system file picker.
    private var pendingSave: MethodChannel.Result? = null
    private var pendingSavePath: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Android 12+: drop the system splash without its fade (the app's
        // first frame is the same logo), then tell the app so its logo intro
        // starts now instead of playing hidden under the splash.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            splashScreen.setOnExitAnimationListener { view ->
                view.remove()
                splashGone = true
                channel?.invokeMethod("splashGone", null)
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "stick/splash",
        ).also {
            it.setMethodCallHandler { call, result ->
                when (call.method) {
                    "isGone" -> result.success(splashGone)
                    "iconShape" -> result.success(iconShape())
                    else -> result.notImplemented()
                }
            }
        }
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "stick/files",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "saveImage" -> saveImage(
                    call.argument<String>("path"),
                    call.argument<String>("name") ?: "stick.png",
                    result,
                )
                else -> result.notImplemented()
            }
        }
    }

    /**
     * Lets the person pick where to save the PNG at [path] (Storage Access
     * Framework, so no storage permission). Answers true once it is written,
     * false if cancelled or it failed.
     */
    private fun saveImage(path: String?, name: String, result: MethodChannel.Result) {
        if (path == null || pendingSave != null) {
            result.success(false)
            return
        }
        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "image/png"
            putExtra(Intent.EXTRA_TITLE, name)
        }
        pendingSave = result
        pendingSavePath = path
        try {
            @Suppress("DEPRECATION")
            startActivityForResult(intent, SAVE_IMAGE_REQUEST)
        } catch (e: ActivityNotFoundException) {
            finishSave(false)
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != SAVE_IMAGE_REQUEST) return
        val uri = data?.data
        val source = pendingSavePath
        if (resultCode != Activity.RESULT_OK || uri == null || source == null) {
            finishSave(false)
            return
        }
        Thread {
            val ok = try {
                contentResolver.openOutputStream(uri)?.use { out ->
                    File(source).inputStream().use { it.copyTo(out) }
                    true
                } ?: false
            } catch (e: Exception) {
                false
            }
            runOnUiThread { finishSave(ok) }
        }.start()
    }

    private fun finishSave(ok: Boolean) {
        val result = pendingSave
        pendingSave = null
        pendingSavePath = null
        result?.success(ok)
    }

    /**
     * The phone's icon mask (circle on Pixel, rounded square on Samsung...)
     * as the centre-to-edge distance at 72 even angles, clockwise from
     * 3 o'clock, as a fraction of half the icon size. Null if unknown.
     */
    private fun iconShape(): List<Double>? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return null
        return try {
            val icon = getDrawable(R.mipmap.ic_launcher) as? AdaptiveIconDrawable
                ?: return null
            val size = 1000
            icon.setBounds(0, 0, size, size)
            val region = Region()
            region.setPath(icon.iconMask, Region(0, 0, size, size))
            val half = size / 2.0
            (0 until 72).map { i ->
                val a = 2 * PI * i / 72
                var inside = 0.0
                var outside = half * 1.5
                repeat(24) {
                    val m = (inside + outside) / 2
                    val x = (half + cos(a) * m).toInt()
                    val y = (half + sin(a) * m).toInt()
                    if (region.contains(x, y)) inside = m else outside = m
                }
                inside / half
            }
        } catch (e: Exception) {
            null
        }
    }
}
