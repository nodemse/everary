package nodemse.app.everary

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

/** Barre d'accès rapide : Bible, Bibliothèque, Culte, Recherche (mêmes icônes et noms que la barre du bas). */
class QuickOpenWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        val accent = WidgetUtils.accent(context, widgetData)

        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_quick_open).apply {
                setTextViewText(R.id.widget_label_bible, WidgetUtils.str(widgetData, "quick_bible", context.getString(R.string.w_bible)))
                setTextViewText(R.id.widget_label_meetings, WidgetUtils.str(widgetData, "quick_meetings", context.getString(R.string.w_meetings)))
                setTextViewText(R.id.widget_label_media, WidgetUtils.str(widgetData, "quick_media", context.getString(R.string.w_media)))
                setTextViewText(R.id.widget_label_search, WidgetUtils.str(widgetData, "quick_search", context.getString(R.string.w_search)))

                WidgetUtils.tint(
                    this, accent, intArrayOf(),
                    intArrayOf(R.id.widget_icon_bible, R.id.widget_icon_meetings, R.id.widget_icon_media, R.id.widget_icon_search)
                )

                WidgetUtils.jwIcon(this, context, R.id.widget_icon_bible, 0xE650, accent, 26f)
                WidgetUtils.jwIcon(this, context, R.id.widget_icon_meetings, 0xE814, accent, 26f)
                WidgetUtils.jwIcon(this, context, R.id.widget_icon_media, 0xE7CA, accent, 26f)
                WidgetUtils.jwIcon(this, context, R.id.widget_icon_search, 0xE776, accent, 26f)

                // Un code de requête distinct par bouton et par widget, sinon les PendingIntent s'écrasent
                setOnClickPendingIntent(R.id.widget_btn_bible, WidgetUtils.openAction(context, "bible", id * 10 + 1))
                setOnClickPendingIntent(R.id.widget_btn_meetings, WidgetUtils.openAction(context, "workship", id * 10 + 2))
                setOnClickPendingIntent(R.id.widget_btn_media, WidgetUtils.openAction(context, "media", id * 10 + 3))
                setOnClickPendingIntent(R.id.widget_btn_search, WidgetUtils.openAction(context, "search", id * 10 + 4))
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
