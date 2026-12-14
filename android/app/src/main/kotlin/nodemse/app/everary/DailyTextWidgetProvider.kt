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

        // Texte de la DATE DU JOUR : Flutter envoie les 14 prochains jours (daily_text_<yyyyMMdd>_text / _date), donc
        // à minuit le widget passe seul au texte suivant, sans que l'app ait besoin de tourner.
        val todayKey = WidgetUtils.todayKey()
        val dayText = widgetData.getString("daily_text_${todayKey}_text", null)
        val dayDate = widgetData.getString("daily_text_${todayKey}_date", null)
        val legacyDay = widgetData.getString("daily_text_day", "") ?: ""
        val hasToday = !dayText.isNullOrEmpty()
        // Ancien format (sans jour enregistré) : on garde l'affichage d'avant. Sinon un texte d'un AUTRE jour n'est
        // jamais montré : mieux vaut inviter à toucher le widget que d'afficher le texte d'hier.
        val legacyFresh = !hasToday && (legacyDay.isEmpty() || legacyDay == todayKey)
        val stale = !hasToday && !legacyFresh

        val dateLabel = when {
            hasToday -> dayDate ?: ""
            stale -> ""
            else -> widgetData.getString("daily_text_date", "") ?: ""
        }
        val bodyText = when {
            hasToday -> dayText!!
            stale -> context.getString(R.string.w_daily_tap_to_open)
            else -> WidgetUtils.str(widgetData, "daily_text_text", context.getString(R.string.w_loading))
        }
        val referenceText = if (hasToday || stale) "" else widgetData.getString("daily_text_reference", "") ?: ""

        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.widget_daily_text).apply {
                setTextViewText(R.id.widget_label, WidgetUtils.str(widgetData, "daily_text_label", context.getString(R.string.widget_daily_text_label)))
                setTextViewText(R.id.widget_date, dateLabel)
                // Texte dessiné avec la vraie police (Wt-ClearText italique) et ajusté pour tenir ENTIÈREMENT dans le widget
                val sc = WidgetUtils.scale(appWidgetManager, id)
                val (wDp, hDp) = WidgetUtils.sizeDp(appWidgetManager, id)
                WidgetUtils.showFittedText(
                    this, context, R.id.widget_text, R.id.widget_text_img,
                    bodyText,
                    wDp, hDp, referenceText.isNotEmpty(), sc, context.getColor(R.color.widget_text)
                )
                WidgetUtils.textOrHide(this, R.id.widget_reference, referenceText)

                WidgetUtils.tint(this, accent, intArrayOf(R.id.widget_date, R.id.widget_reference), intArrayOf(R.id.widget_icon))
                WidgetUtils.jwIcon(this, context, R.id.widget_icon, 0xE67B, accent, 16f)
                WidgetUtils.refreshButton(this, context, R.id.widget_refresh, accent, id)
                setOnClickPendingIntent(R.id.widget_container, WidgetUtils.openAction(context, "daily-text", id))
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
