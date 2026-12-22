package nodemse.app.everary

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

/** Chrono de prédication : le temps défile tout seul (Chronometer). Clic : ouvre le chrono. */
class TimerWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        val accent = WidgetUtils.accent(context, widgetData)
        val running = widgetData.getString("timer_running", "0") == "1"
        val start = widgetData.getString("timer_base", "")?.toLongOrNull() ?: System.currentTimeMillis()

        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_timer).apply {
                setTextViewText(R.id.widget_label, WidgetUtils.str(widgetData, "timer_label", context.getString(R.string.widget_timer_label)))
                setTextViewText(R.id.widget_status, widgetData.getString("timer_state", "") ?: "")
                if (running) {
                    setViewVisibility(R.id.widget_chronometer, View.VISIBLE)
                    setViewVisibility(R.id.widget_value1, View.GONE)
                    val base = SystemClock.elapsedRealtime() - (System.currentTimeMillis() - start)
                    setChronometer(R.id.widget_chronometer, base, null, true)
                } else {
                    setViewVisibility(R.id.widget_chronometer, View.GONE)
                    setViewVisibility(R.id.widget_value1, View.VISIBLE)
                    setTextViewText(R.id.widget_value1, widgetData.getString("timer_text", "0:00:00"))
                }
                setTextColor(R.id.widget_label, accent)
                setOnClickPendingIntent(R.id.widget_container, WidgetUtils.openAction(context, "timer", id))
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
