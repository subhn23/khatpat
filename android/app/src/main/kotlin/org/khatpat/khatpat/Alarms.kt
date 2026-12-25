package org.khatpat.khatpat

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.RingtoneManager
import android.util.Log
import org.json.JSONArray
import org.json.JSONObject
import java.util.Calendar

private const val CHANNEL = "alerts"

/**
 * The system alarms behind countdowns and reminders. The list is kept so it can
 * be set again after a restart or a change of time.
 */
object Alarms {
    private fun prefs(c: Context) = c.getSharedPreferences("alarms", Context.MODE_PRIVATE)

    private fun saved(c: Context): List<JSONObject> {
        val list = JSONArray(prefs(c).getString("list", "[]"))
        return (0 until list.length()).map { list.getJSONObject(it) }
    }

    private fun intent(c: Context, id: Int) = PendingIntent.getBroadcast(
        c, id,
        Intent(c, AlarmReceiver::class.java).putExtra("id", id),
        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
    )

    fun replace(c: Context, items: List<*>) {
        val list = JSONArray()
        items.forEach { list.put(JSONObject(it as Map<*, *>)) }
        val kept = (0 until list.length()).map { list.getJSONObject(it).getInt("id") }.toSet()
        val manager = c.getSystemService(AlarmManager::class.java)
        val soon = System.currentTimeMillis() + 5000
        for (old in saved(c)) {
            val id = old.getInt("id")
            // One that is just due may not have been delivered yet: let it ring.
            if (id !in kept && old.optLong("next") > soon) manager.cancel(intent(c, id))
        }
        prefs(c).edit().putString("list", list.toString()).apply()
        setAll(c)
    }

    fun setAll(c: Context) {
        val now = System.currentTimeMillis()
        val list = JSONArray()
        for (item in saved(c)) {
            val next = next(item, now)
            if (next != null) set(c, item.getInt("id"), next)
            list.put(item.put("next", next ?: 0L))
        }
        prefs(c).edit().putString("list", list.toString()).apply()
    }

    private fun set(c: Context, id: Int, at: Long) {
        val manager = c.getSystemService(AlarmManager::class.java)
        try {
            val show = PendingIntent.getActivity(
                c, 0, Intent(c, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE,
            )
            manager.setAlarmClock(AlarmManager.AlarmClockInfo(at, show), intent(c, id))
        } catch (e: SecurityException) {
            Log.w("Khatpat", "Exact alarms are not allowed; this one may be late", e)
            manager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, intent(c, id))
        }
    }

    /** When [item] next rings after [after], or null if it never will. */
    private fun next(item: JSONObject, after: Long): Long? {
        val days = item.optJSONArray("days")
        if (days == null || days.length() == 0) {
            val at = item.optLong("at")
            return if (at > after) at else null
        }
        // Dart counts Monday as 1; Calendar counts Sunday as 1.
        val wanted = (0 until days.length()).map { days.getInt(it) % 7 + 1 }.toSet()
        for (d in 0..7) {
            val t = Calendar.getInstance().apply {
                timeInMillis = after
                add(Calendar.DAY_OF_MONTH, d)
                set(Calendar.HOUR_OF_DAY, item.getInt("hour"))
                set(Calendar.MINUTE, item.getInt("minute"))
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }
            if (t.timeInMillis > after && t.get(Calendar.DAY_OF_WEEK) in wanted) return t.timeInMillis
        }
        return null
    }

    /** Sounds or notifies for alarm [id], then sets its next time. */
    fun ring(c: Context, id: Int) {
        val item = saved(c).firstOrNull { it.getInt("id") == id }
        // A countdown is dropped from the list as soon as the app sees it end.
        val text = item?.optString("text") ?: "Time is up."
        if (MainActivity.visible) {
            val sound = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            RingtoneManager.getRingtone(c, sound)?.play()
        } else {
            val manager = c.getSystemService(NotificationManager::class.java)
            manager.createNotificationChannel(
                NotificationChannel(CHANNEL, "Timer and reminders", NotificationManager.IMPORTANCE_HIGH)
                    .apply { enableVibration(true) },
            )
            val open = PendingIntent.getActivity(
                c, 0, Intent(c, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE,
            )
            manager.notify(
                id,
                Notification.Builder(c, CHANNEL)
                    .setSmallIcon(R.drawable.ic_alert)
                    .setContentTitle("Khatpat")
                    .setContentText(text)
                    .setCategory(Notification.CATEGORY_REMINDER)
                    .setContentIntent(open)
                    .setAutoCancel(true)
                    .build(),
            )
        }
        if (item != null) setAll(c)
    }
}

class AlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        Alarms.ring(context, intent.getIntExtra("id", 0))
    }
}

/** Alarms are lost on restart and drift if the clock or time zone changes. */
class RestartReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        Alarms.setAll(context)
    }
}
