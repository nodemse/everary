package nodemse.app.everary

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

/** Texte du jour : date + texte + référence. Clic : ouvre le texte du jour dans l'app. */
class DailyTextWidgetProvider : SizedWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        val accent = WidgetUtils.accent(context, widgetData)

        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_daily_text).apply {
                setTextViewText(R.id.widget_label, WidgetUtils.str(widgetData, "daily_text_label", context.getString(R.string.widget_daily_text_label)))
                setTextViewText(R.id.widget_date, widgetData.getString("daily_text_date", "") ?: "")
                // Texte dessiné avec la vraie police (Wt-ClearText italique) et ajusté pour tenir ENTIÈREMENT dans le widget
                val sc = WidgetUtils.scale(appWidgetManager, id)
                val (wDp, hDp) = WidgetUtils.sizeDp(appWidgetManager, id)
                val reference = widgetData.getString("daily_text_reference", "") ?: ""
                WidgetUtils.showFittedText(
                    this, context, R.id.widget_text, R.id.widget_text_img,
                    WidgetUtils.str(widgetData, "daily_text_text", context.getString(R.string.w_loading)),
                    wDp, hDp, reference.isNotEmpty(), sc, context.getColor(R.color.widget_text)
                )
                WidgetUtils.textOrHide(this, R.id.widget_reference, widgetData.getString("daily_text_reference", "") ?: "")

                WidgetUtils.tint(this, accent, intArrayOf(R.id.widget_date, R.id.widget_reference), intArrayOf(R.id.widget_icon))
                WidgetUtils.jwIcon(this, context, R.id.widget_icon, 0xE67B, accent, 16f)
                WidgetUtils.refreshButton(this, context, R.id.widget_refresh, accent, id)
                setOnClickPendingIntent(R.id.widget_container, WidgetUtils.openAction(context, "daily-text", id))
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
