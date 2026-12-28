package dev.wallas.ythread

import android.Manifest
import android.app.NotificationManager
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.util.AtomicFile
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONException
import java.io.File
import java.io.FileNotFoundException
import java.io.IOException

class MainActivity : FlutterActivity() {
    /** Waits for the answer to the system's question about notifying. */
    private var asking: MethodChannel.Result? = null

    /** The task of a reminder that was tapped, until Dart takes it. */
    private var opened: String? = null
    private var reminders: MethodChannel? = null

    private fun note(intent: Intent) {
        val action = intent.action ?: return
        // Coming back from the recent apps repeats the old tap.
        val again = intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0
        if (action.startsWith(OPEN) && !again) opened = action.removePrefix(OPEN)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        note(intent)
        reminders?.invokeMethod("opened", null)
    }

    private val allowed: Boolean
        get() = getSystemService(NotificationManager::class.java).areNotificationsEnabled()

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        asking?.success(allowed)
        asking = null
    }

    private fun ask(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            asking?.success(false)
            asking = result
            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 1)
        } else {
            result.success(allowed)
        }
    }

    private fun openSettings() {
        startActivity(
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                    .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
            } else {
                Intent(
                    Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                    Uri.fromParts("package", packageName, null),
                )
            },
        )
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        // The first Flutter frame shows the same snail in the same place. Android
        // would fade its own out first, which reads as a blink.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            splashScreen.setOnExitAnimationListener { it.remove() }
        }
        super.onCreate(savedInstanceState)
        if (savedInstanceState == null) note(intent)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        super.cleanUpFlutterEngine(flutterEngine)
        Reminders.onLater = null
        reminders = null
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // An empty file says the welcome was seen. This folder is never backed up.
        val seen = File(noBackupFilesDir, "welcomed")
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dev.wallas.ythread/welcomed")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "read" -> result.success(seen.exists())
                    "write" ->
                        try {
                            seen.createNewFile()
                            result.success(null)
                        } catch (e: IOException) {
                            result.error("write", e.message, null)
                        }
                    else -> result.notImplemented()
                }
            }
        reminders =
            MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dev.wallas.ythread/reminders")
        reminders?.setMethodCallHandler { call, result ->
                when (call.method) {
                    "takeOpened" -> {
                        result.success(opened)
                        opened = null
                    }
                    "takeLater" ->
                        try {
                            result.success(Reminders.takeLater(this))
                        } catch (e: IOException) {
                            result.error("takeLater", e.message, null)
                        } catch (e: JSONException) {
                            result.error("takeLater", e.message, null)
                        }
                    "allowed" -> result.success(allowed)
                    "ask" -> ask(result)
                    "openSettings" -> {
                        openSettings()
                        result.success(null)
                    }
                    "schedule" ->
                        try {
                            Reminders.replace(this, call.arguments as String)
                            result.success(null)
                        } catch (e: IOException) {
                            result.error("schedule", e.message, null)
                        } catch (e: JSONException) {
                            result.error("schedule", e.message, null)
                        }
                    else -> result.notImplemented()
                }
            }
        Reminders.onLater = { reminders?.invokeMethod("later", null) }
        // What was written down. Also out of backups.
        val tasks = File(noBackupFilesDir, "tasks.json")
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dev.wallas.ythread/saved")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "read" -> result.success(AtomicFile(tasks).readText())
                        "write" -> {
                            AtomicFile(tasks).writeText(call.arguments as String)
                            result.success(null)
                        }
                        "setAside" -> {
                            val aside = File(noBackupFilesDir, "tasks.unreadable.json")
                            if (!tasks.renameTo(aside)) throw IOException("Could not rename")
                            result.success(null)
                        }
                        else -> result.notImplemented()
                    }
                } catch (e: IOException) {
                    result.error(call.method, e.message, null)
                }
            }
    }
}

/** Null when nothing was saved yet. A write that was cut short is undone. */
fun AtomicFile.readText(): String? =
    try {
        openRead().use { it.readBytes().decodeToString() }
    } catch (e: FileNotFoundException) {
        null
    }

/** All of it, or what was there before. */
fun AtomicFile.writeText(text: String) {
    val stream = startWrite()
    try {
        stream.write(text.encodeToByteArray())
        finishWrite(stream)
    } catch (e: IOException) {
        failWrite(stream)
        throw e
    }
}
