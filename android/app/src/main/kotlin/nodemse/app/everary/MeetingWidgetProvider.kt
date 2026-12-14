package nodemse.app.everary

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

/** Prochaine réunion : type, date/heure, programme et compte à rebours (recalculé à l'affichage). */
class MeetingWidgetProvider : SizedWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        val accent = WidgetUtils.accent(context, widgetData)
        val countdown = WidgetUtils.countdown(widgetData, "meeting", WidgetUtils.millis(widgetData, "meeting_ts"))

        for (id in appWidgetIds) {
            val sc = WidgetUtils.scale(appWidgetManager, id)
            val views = RemoteViews(context.packageName, R.layout.widget_meeting).apply {
                setTextViewText(R.id.widget_label, WidgetUtils.str(widgetData, "meeting_label", context.getString(R.string.w_head_meeting)))
                setTextViewText(R.id.widget_title, WidgetUtils.str(widgetData, "meeting_title", context.getString(R.string.w_loading)))
                setTextViewText(R.id.widget_subtitle, widgetData.getString("meeting_subtitle", "") ?: "")
                WidgetUtils.textOrHide(this, R.id.widget_program, widgetData.getString("meeting_program", "") ?: "")
                WidgetUtils.textOrHide(this, R.id.widget_countdown, countdown)

                WidgetUtils.tint(this, accent, intArrayOf(R.id.widget_label, R.id.widget_countdown), intArrayOf(R.id.widget_icon))
                WidgetUtils.sp(this, R.id.widget_label, 11f, sc)
                WidgetUtils.sp(this, R.id.widget_title, 18f, sc)
                WidgetUtils.sp(this, R.id.widget_subtitle, 13f, sc)
                WidgetUtils.sp(this, R.id.widget_program, 12f, sc)
                WidgetUtils.sp(this, R.id.widget_countdown, 13f, sc)
                // Programme : uniquement des lignes ENTIÈRES dans la place restante (plus de ligne coupée en deux)
                val (wDp, hDp) = WidgetUtils.sizeDp(appWidgetManager, id)
                val title = WidgetUtils.str(widgetData, "meeting_title", context.getString(R.string.w_loading))
                val titleLines = if (title.length * 18f * sc * 0.55f > (wDp - 32)) 2 else 1
                val line = 1.25f // hauteur d'une ligne = taille x 1,25
                val used = 32f + maxOf(16f, 11f * sc * line) + 8f + titleLines * 18f * sc * line +
                    (2f + 13f * sc * line) + (if (countdown.isEmpty()) 0f else 13f * sc * line) + 6f
                val programLines = ((hDp - used) / (12f * sc * line)).toInt().coerceIn(0, 6)
                if (programLines == 0) setViewVisibility(R.id.widget_program, android.view.View.GONE)
                else setInt(R.id.widget_program, "setMaxLines", programLines)
                setInt(R.id.widget_title, "setMaxLines", titleLines)
                WidgetUtils.jwIcon(this, context, R.id.widget_icon, 0xE67D, accent, 16f)
                WidgetUtils.refreshButton(this, context, R.id.widget_refresh, accent, id)
                // Ouvre directement le document de CETTE réunion (type + date), pas seulement la page Réunions
                val type = widgetData.getString("meeting_type", "") ?: ""
                val ts = widgetData.getString("meeting_ts", "") ?: ""
                // Réunion déjà passée (l'app n'a pas encore recalculé la suivante) : on ouvre la page Réunions,
                // jamais le document d'une réunion terminée.
                val upcoming = (ts.toLongOrNull() ?: 0L) > System.currentTimeMillis() - 2 * 3_600_000L
                val action = if (type.isNotEmpty() && ts.isNotEmpty() && upcoming) "meeting?type=$type&ts=$ts" else "meetings"
                setOnClickPendingIntent(R.id.widget_container, WidgetUtils.openAction(context, action, id))
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
