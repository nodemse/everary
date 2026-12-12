package nodemse.app.everary

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

/** Compte à rebours vers le Mémorial (jours restants recalculés à l'affichage). */
class MemorialWidgetProvider : SizedWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        val accent = WidgetUtils.accent(context, widgetData)
        val ts = WidgetUtils.millis(widgetData, "memorial_ts")
        // Date inconnue (pas encore annoncée) : message fourni par Flutter
        val countdown = WidgetUtils.countdown(widgetData, "memorial", ts)
            .ifEmpty { widgetData.getString("memorial_unknown", "") ?: "" }
            .ifEmpty { context.getString(R.string.w_loading) }

        for (id in appWidgetIds) {
            val sc = WidgetUtils.scale(appWidgetManager, id)
            val views = RemoteViews(context.packageName, R.layout.widget_memorial).apply {
                setTextViewText(R.id.widget_label, WidgetUtils.str(widgetData, "memorial_label", context.getString(R.string.w_head_memorial)))
                setTextViewText(R.id.widget_countdown, countdown)
                WidgetUtils.textOrHide(this, R.id.widget_subtitle, if (ts == null) "" else (widgetData.getString("memorial_date", "") ?: ""))

                WidgetUtils.tint(this, accent, intArrayOf(R.id.widget_label), intArrayOf(R.id.widget_icon))
                setTextColor(R.id.widget_countdown, accent)
                WidgetUtils.sp(this, R.id.widget_label, 11f, sc)
                WidgetUtils.sp(this, R.id.widget_countdown, 24f, sc)
                WidgetUtils.sp(this, R.id.widget_subtitle, 13f, sc)
                WidgetUtils.jwIcon(this, context, R.id.widget_icon, 0xE89C, accent, 16f)
                setOnClickPendingIntent(R.id.widget_container, WidgetUtils.openAction(context, "memorial", id))
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
