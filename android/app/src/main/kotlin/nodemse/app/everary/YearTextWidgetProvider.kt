package nodemse.app.everary

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

/** Texte de l'année (récupéré depuis WOL par l'app, langue choisie dans les réglages). */
class YearTextWidgetProvider : SizedWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        val accent = WidgetUtils.accent(context, widgetData)

        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_yeartext).apply {
                setTextViewText(R.id.widget_label, WidgetUtils.str(widgetData, "yeartext_label", context.getString(R.string.w_head_yeartext)))
                // Texte dessiné avec la vraie police (Wt-ClearText italique) et ajusté pour tenir ENTIÈREMENT dans le widget
                val sc = WidgetUtils.scale(appWidgetManager, id)
                val (wDp, hDp) = WidgetUtils.sizeDp(appWidgetManager, id)
                val reference = widgetData.getString("yeartext_reference", "") ?: ""
                WidgetUtils.showFittedText(
                    this, context, R.id.widget_text, R.id.widget_text_img,
                    WidgetUtils.str(widgetData, "yeartext_text", context.getString(R.string.w_loading)),
                    wDp, hDp, reference.isNotEmpty(), sc, context.getColor(R.color.widget_text)
                )
                WidgetUtils.textOrHide(this, R.id.widget_reference, widgetData.getString("yeartext_reference", "") ?: "")

                WidgetUtils.tint(this, accent, intArrayOf(R.id.widget_label, R.id.widget_reference), intArrayOf(R.id.widget_icon))
                WidgetUtils.jwIcon(this, context, R.id.widget_icon, 0xE832, accent, 16f)
                setOnClickPendingIntent(R.id.widget_container, WidgetUtils.openAction(context, "yeartext", id))
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
