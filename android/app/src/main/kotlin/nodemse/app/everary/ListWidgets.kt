package nodemse.app.everary

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

/**
 * Base des widgets « liste » (compteur + 3 premières personnes). Données Flutter, préfixe [prefix] :
 * <prefix>_label, _count, _subtitle, _itemN, _itemN_sub.
 */
abstract class ListWidgetProvider(
    private val prefix: String,
    private val action: String,
    private val icon: Int,
    private val fallbackLabel: Int
) : SizedWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        val accent = WidgetUtils.accent(context, widgetData)
        fun s(key: String) = widgetData.getString("${prefix}_$key", "") ?: ""

        val items = listOf(
            Triple(R.id.widget_item1, R.id.widget_item1_sub, "item1"),
            Triple(R.id.widget_item2, R.id.widget_item2_sub, "item2"),
            Triple(R.id.widget_item3, R.id.widget_item3_sub, "item3")
        )

        for (id in appWidgetIds) {
            val sc = WidgetUtils.scale(appWidgetManager, id)
            val views = RemoteViews(context.packageName, R.layout.widget_list).apply {
                setTextViewText(R.id.widget_label, WidgetUtils.str(widgetData, "${prefix}_label", context.getString(fallbackLabel)))
                setTextViewText(R.id.widget_count, s("count").ifEmpty { "0" })
                WidgetUtils.textOrHide(this, R.id.widget_subtitle, s("subtitle"))
                items.forEach { (title, sub, key) ->
                    WidgetUtils.textOrHide(this, title, s(key))
                    WidgetUtils.textOrHide(this, sub, if (s(key).isEmpty()) "" else s("${key}_sub"))
                }
                WidgetUtils.tint(this, accent, intArrayOf(R.id.widget_label, R.id.widget_count), intArrayOf())
                WidgetUtils.sp(this, R.id.widget_label, 11f, sc)
                WidgetUtils.sp(this, R.id.widget_count, 22f, sc)
                WidgetUtils.sp(this, R.id.widget_subtitle, 12f, sc)
                items.forEach { (title, sub, _) ->
                    WidgetUtils.sp(this, title, 15f, sc)
                    WidgetUtils.sp(this, sub, 12f, sc)
                }
                WidgetUtils.jwIcon(this, context, R.id.widget_icon, icon, accent, 16f)
                WidgetUtils.refreshButton(this, context, R.id.widget_refresh, accent, id)
                setOnClickPendingIntent(R.id.widget_container, WidgetUtils.openAction(context, action, id))
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}

/** Nouvelles visites : nombre de personnes à revoir + les premières. */
class VisitsWidgetProvider : ListWidgetProvider("visits", "visits", 0xE7BE, R.string.widget_visits_label)

/** Cours bibliques actifs. */
class StudiesWidgetProvider : ListWidgetProvider("studies", "studies", 0xE7BC, R.string.widget_studies_label)
