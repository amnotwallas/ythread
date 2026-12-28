package dev.wallas.ythread

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.graphics.drawable.Icon
import android.os.Build
import android.util.AtomicFile
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.util.Calendar
import java.util.GregorianCalendar
import java.util.Locale

private const val DUE = "dev.wallas.ythread.DUE."
const val OPEN = "dev.wallas.ythread.OPEN."
private const val LATER = "dev.wallas.ythread.LATER."
private const val CHANNEL = "reminders"

/**
 * One alarm for each reminder to come. They are also kept in a file, because
 * Android only holds the alarm and not what it was for. The ones on screen stay
 * in "shown" in case they are put off, and "putOff" waits for Dart to take it.
 */
object Reminders {
    /** Tells Dart that one was put off, while the app is alive. */
    var onLater: (() -> Unit)? = null

    private fun file(context: Context) =
        AtomicFile(File(context.noBackupFilesDir, "reminders.json"))

    private fun read(context: Context) =
        JSONObject(file(context).readText() ?: """{"coming":[]}""")

    private fun JSONArray.objects() = List(length()) { getJSONObject(it) }

    private fun JSONObject.shown() = optJSONArray("shown")?.objects() ?: emptyList()

    private fun broadcast(context: Context, action: String): PendingIntent =
        PendingIntent.getBroadcast(
            context,
            0,
            Intent(context, ReminderReceiver::class.java).setAction(action),
            PendingIntent.FLAG_IMMUTABLE,
        )

    private fun alarm(context: Context, id: String) = broadcast(context, DUE + id)

    /** Takes the place of everything scheduled before. */
    fun replace(context: Context, text: String) {
        val plan = JSONObject(text)
        val coming = plan.getJSONArray("coming")
        val arrived = plan.getJSONArray("arrived").let { ids ->
            List(ids.length()) { ids.getString(it) }.toSet()
        }
        val next = coming.objects().map { it.getString("id") }.toSet()
        val alarms = context.getSystemService(AlarmManager::class.java)
        val before = read(context)
        for (old in before.getJSONArray("coming").objects()) {
            val id = old.getString("id")
            when {
                id in next -> {}
                // Due this very moment, or put off and Dart does not know yet: let it come.
                id in arrived -> coming.put(old)
                else -> alarms.cancel(alarm(context, id))
            }
        }
        plan.put(
            "shown",
            JSONArray(before.shown().filter { it.getString("id") in arrived }),
        )
        before.optJSONObject("putOff")?.let { plan.put("putOff", it) }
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

    /** Shows one reminder. */
    fun come(context: Context, id: String) {
        val plan = read(context)
        val all = plan.getJSONArray("coming").objects()
        val reminder = all.firstOrNull { it.getString("id") == id } ?: return
        plan.put("coming", JSONArray(all.filter { it !== reminder }))
        plan.put(
            "shown",
            JSONArray(plan.shown().filter { it.getString("id") != id } + reminder),
        )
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
            .setColor(context.getColor(R.color.thread))
            .setLargeIcon(
                Icon.createWithResource(
                    context,
                    if (reminder.optBoolean("awake", true)) {
                        R.drawable.snail_awake
                    } else {
                        R.drawable.snail_asleep
                    },
                ),
            )
            .setContentTitle(reminder.getString("title"))
            .setContentIntent(open)
            .setCategory(Notification.CATEGORY_REMINDER)
            .setAutoCancel(true)
        if (reminder.has("body")) {
            val body = reminder.getString("body")
            builder.setContentText(body).setStyle(Notification.BigTextStyle().bigText(body))
        }
        // A plan from before this button has no words for it.
        if (plan.has("button")) {
            builder.addAction(
                Notification.Action.Builder(
                    null as Icon?,
                    plan.getString("button"),
                    broadcast(context, LATER + id),
                ).build(),
            )
        }
        manager.notify(id, 0, builder.build())
    }

    /** The same reminder once more in an hour. The app may be closed. */
    fun later(context: Context, id: String) {
        context.getSystemService(NotificationManager::class.java).cancel(id, 0)
        val plan = read(context)
        val shown = plan.shown()
        val reminder = shown.firstOrNull { it.getString("id") == id } ?: return
        val at = GregorianCalendar().apply { add(Calendar.HOUR_OF_DAY, 1) }
        reminder
            .put("year", at[Calendar.YEAR])
            .put("month", at[Calendar.MONTH] + 1)
            .put("day", at[Calendar.DAY_OF_MONTH])
            .put("hour", at[Calendar.HOUR_OF_DAY])
            .put("minute", at[Calendar.MINUTE])
        plan.put("shown", JSONArray(shown.filter { it !== reminder }))
        plan.getJSONArray("coming").put(reminder)
        val putOff = plan.optJSONObject("putOff") ?: JSONObject().also { plan.put("putOff", it) }
        putOff.put(id, String.format(Locale.ROOT, "%1\$tY-%1\$tm-%1\$tdT%1\$tH:%1\$tM", at))
        file(context).writeText(plan.toString())
        set(context)
        onLater?.invoke()
    }

    /** What was put off since the last time, by task. */
    fun takeLater(context: Context): Map<String, String> {
        val plan = read(context)
        val putOff = plan.remove("putOff") as? JSONObject ?: return emptyMap()
        file(context).writeText(plan.toString())
        return putOff.keys().asSequence().associateWith { putOff.getString(it) }
    }
}

class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        if (action.startsWith(DUE)) {
            Reminders.come(context, action.removePrefix(DUE))
        } else if (action.startsWith(LATER)) {
            Reminders.later(context, action.removePrefix(LATER))
        } else {
            // Restarted, updated, or the clock changed.
            Reminders.set(context)
        }
    }
}
