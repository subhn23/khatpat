package org.khatpat.khatpat

import android.Manifest
import android.app.Activity
import android.app.NotificationManager
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

private const val SAVE = 1
private const val OPEN = 2

/** A backup is small; anything much larger is not one. */
private const val LARGEST_FILE = 5 * 1024 * 1024

class MainActivity : FlutterActivity() {
    companion object {
        /** Whether the app is on screen, so an alarm need only sound. */
        @Volatile var visible = false
    }

    private val noise = Noise()
    private var waiting: MethodChannel.Result? = null
    private var toSave = ""

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // A clock is for looking at: keep the screen on while it shows.
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }

    override fun onStart() {
        super.onStart()
        visible = true
    }

    override fun onStop() {
        visible = false
        noise.stop()
        super.onStop()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "khatpat/native")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "schedule" -> {
                        Alarms.replace(this, call.arguments as List<*>)
                        result.success(null)
                    }
                    "notify" -> result.success(allowNotifications())
                    "noise" -> {
                        noise.play(call.arguments as String?)
                        result.success(null)
                    }
                    "save" -> {
                        toSave = call.argument<String>("text")!!
                        pick(
                            Intent(Intent.ACTION_CREATE_DOCUMENT)
                                .setType("application/json")
                                .putExtra(Intent.EXTRA_TITLE, call.argument<String>("name")),
                            SAVE, result,
                        )
                    }
                    "open" -> pick(Intent(Intent.ACTION_OPEN_DOCUMENT).setType("*/*"), OPEN, result)
                    else -> result.notImplemented()
                }
            }
    }

    private fun allowNotifications(): Boolean {
        val enabled = getSystemService(NotificationManager::class.java).areNotificationsEnabled()
        if (!enabled && Build.VERSION.SDK_INT >= 33 &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        ) {
            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 0)
            // The system is asking now; only a refusal is worth a warning.
            return true
        }
        return enabled
    }

    private fun pick(intent: Intent, request: Int, result: MethodChannel.Result) {
        waiting?.success(null)
        waiting = result
        try {
            startActivityForResult(intent.addCategory(Intent.CATEGORY_OPENABLE), request)
        } catch (e: Exception) {
            waiting = null
            result.error("no-picker", e.message, null)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != SAVE && requestCode != OPEN) return
        val result = waiting ?: return
        waiting = null
        val uri: Uri? = if (resultCode == Activity.RESULT_OK) data?.data else null
        try {
            if (uri == null) {
                result.success(if (requestCode == SAVE) false else null)
            } else if (requestCode == SAVE) {
                contentResolver.openOutputStream(uri, "wt")!!.use { it.write(toSave.toByteArray()) }
                result.success(true)
            } else {
                val bytes = contentResolver.openInputStream(uri)!!.use { input ->
                    val out = java.io.ByteArrayOutputStream()
                    val buffer = ByteArray(8192)
                    while (out.size() <= LARGEST_FILE) {
                        val n = input.read(buffer)
                        if (n < 0) break
                        out.write(buffer, 0, n)
                    }
                    out.toByteArray()
                }
                result.success(if (bytes.size > LARGEST_FILE) "" else String(bytes))
            }
        } catch (e: Exception) {
            result.error("file", e.message, null)
        }
    }
}
