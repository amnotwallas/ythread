package dev.wallas.ythread

import android.os.Build
import android.os.Bundle
import android.util.AtomicFile
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileNotFoundException
import java.io.IOException

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        // The first Flutter frame shows the same snail in the same place. Android
        // would fade its own out first, which reads as a blink.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            splashScreen.setOnExitAnimationListener { it.remove() }
        }
        super.onCreate(savedInstanceState)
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
