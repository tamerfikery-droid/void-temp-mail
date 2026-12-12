package com.voidstudio.tempmail

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.widget.RemoteViews
import java.text.DateFormat
import java.util.Date

/** Only stores service status, never mailbox addresses, credentials or messages. */
class MailWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) manager.updateAppWidget(id, views(context))
    }
    companion object {
        private fun prefs(context: Context) = context.getSharedPreferences("void_widget_status", Context.MODE_PRIVATE)
        fun updateStatus(context: Context, status: String, checked: Long) {
            val safe = if (status in setOf("online", "limited", "unavailable")) status else "unknown"
            prefs(context).edit().putString("status", safe).putLong("checked", checked).apply()
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, MailWidget::class.java))
            for (id in ids) manager.updateAppWidget(id, views(context))
        }
        private fun views(context: Context): RemoteViews {
            val v = RemoteViews(context.packageName, R.layout.void_mail_widget)
            val status = when (prefs(context).getString("status", "unknown")) {
                "online" -> R.string.void_widget_ok
                "limited" -> R.string.void_widget_limited
                "unavailable" -> R.string.void_widget_failed
                else -> R.string.void_widget_unknown
            }
            v.setTextViewText(R.id.void_widget_status, context.getString(status))
            val checked = prefs(context).getLong("checked", 0L)
            v.setTextViewText(R.id.void_widget_time, if (checked > 0) DateFormat.getDateTimeInstance(DateFormat.SHORT, DateFormat.SHORT).format(Date(checked)) else context.getString(R.string.void_widget_open))
            val launch = context.packageManager.getLaunchIntentForPackage(context.packageName)
            if (launch != null) v.setOnClickPendingIntent(R.id.void_widget_root, PendingIntent.getActivity(context, 720, launch, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT))
            return v
        }
    }
}
