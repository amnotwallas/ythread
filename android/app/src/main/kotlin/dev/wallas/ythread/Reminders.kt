package dev.wallas.ythread

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.AtomicFile
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.util.GregorianCalendar

private const val DUE = "dev.wallas.ythread.DUE."
const val OPEN = "dev.wallas.ythread.OPEN."
private const val CHANNEL = "reminders"

/**
 * One alarm for each reminder to come. They are also kept in a file, because
 * Android only holds the alarm and not what it was for.
 */
object Reminders {
    private fun file(context: Context) =
        AtomicFile(File(context.noBackupFilesDir, "reminders.json"))

    private fun read(context: Context) =
        JSONObject(file(context).readText() ?: """{"coming":[]}""")

    private fun JSONArray.objects() = List(length()) { getJSONObject(it) }

    private fun alarm(context: Context, id: String): PendingIntent =
        PendingIntent.getBroadcast(
            context,
            0,
            Intent(context, ReminderReceiver::class.java).setAction(DUE + id),
            PendingIntent.FLAG_IMMUTABLE,
        )

    /** Takes the place of everything scheduled before. */
    fun replace(context: Context, text: String) {
        val plan = JSONObject(text)
        val coming = plan.getJSONArray("coming")
        val arrived = plan.getJSONArray("arrived").let { ids ->
            List(ids.length()) { ids.getString(it) }.toSet()
        }
        val next = coming.objects().map { it.getString("id") }.toSet()
        val alarms = context.getSystemService(AlarmManager::class.java)
        for (old in read(context).getJSONArray("coming").objects()) {
            val id = old.getString("id")
            when {
                id in next -> {}
                // Due this very moment and not delivered yet: let it come.
                id in arrived -> coming.put(old)
                else -> alarms.cancel(alarm(context, id))
            }
        }
        file(context).writeText(plan.toString())
        set(context)
        val manager = context.getSystemService(NotificationManager::class.java)
        for (shown in manager.activeNotifications) {
            if (shown.tag !in arrived) manager.cancel(shown.tag, shown.id)
        }
    }

    /** Gives Android every alarm. One whose time passed goes off at once. */
    fun set(context: Context) {
        val alarms = context.getSystemService(AlarmManager::class.java)
        for (reminder in read(context).getJSONArray("coming").objects()) {
            val at = GregorianCalendar(
                reminder.getInt("year"),
                reminder.getInt("month") - 1,
                reminder.getInt("day"),
                reminder.getInt("hour"),
                reminder.getInt("minute"),
            ).timeInMillis
            val pending = alarm(context, reminder.getString("id"))
            val exact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
                alarms.canScheduleExactAlarms()
            if (exact) {
                alarms.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pending)
            } else {
                alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pending)
            }
        }
    }

    /** Shows one reminder and forgets it. */
    fun come(context: Context, id: String) {
        val plan = read(context)
        val all = plan.getJSONArray("coming").objects()
        val reminder = all.firstOrNull { it.getString("id") == id } ?: return
        plan.put("coming", JSONArray(all.filter { it !== reminder }))
        file(context).writeText(plan.toString())

        val manager = context.getSystemService(NotificationManager::class.java)
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            manager.createNotificationChannel(
                NotificationChannel(
                    CHANNEL,
                    plan.getString("channel"),
                    NotificationManager.IMPORTANCE_HIGH,
                ),
            )
            Notification.Builder(context, CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
                .setPriority(Notification.PRIORITY_HIGH)
                .setDefaults(Notification.DEFAULT_ALL)
        }
        val open = PendingIntent.getActivity(
            context,
            0,
            Intent(context, MainActivity::class.java)
                .setAction(OPEN + id)
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
            PendingIntent.FLAG_IMMUTABLE,
        )
        builder
            .setSmallIcon(R.drawable.ic_reminder)
            .setContentTitle(reminder.getString("title"))
            .setContentIntent(open)
            .setCategory(Notification.CATEGORY_REMINDER)
            .setAutoCancel(true)
        if (reminder.has("body")) builder.setContentText(reminder.getString("body"))
        manager.notify(id, 0, builder.build())
    }
}

class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        if (action.startsWith(DUE)) {
            Reminders.come(context, action.removePrefix(DUE))
        } else {
            // Restarted, updated, or the clock changed.
            Reminders.set(context)
        }
    }
}
