package nodemse.app.everary

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews

/** Lecture de la Bible : le prochain passage à lire ; un toucher l'ouvre. */
class ReadingWidgetProvider : SizedWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        val accent = WidgetUtils.accent(context, widgetData)

        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_reading).apply {
                setTextViewText(R.id.widget_label, WidgetUtils.str(widgetData, "reading_label", context.getString(R.string.w_head_reading)))
                setTextViewText(R.id.widget_text, WidgetUtils.str(widgetData, "reading_passage", context.getString(R.string.w_loading)))
                WidgetUtils.textOrHide(this, R.id.widget_reference, widgetData.getString("reading_detail", "") ?: "")

                WidgetUtils.tint(this, accent, intArrayOf(R.id.widget_label), intArrayOf(R.id.widget_icon))
                WidgetUtils.jwIcon(this, context, R.id.widget_icon, 0xE650, accent, 16f)
                setOnClickPendingIntent(R.id.widget_container, WidgetUtils.openAction(context, "reading", id))
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
