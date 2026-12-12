package nodemse.app.everary

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

/**
 * Service : même présentation que la page Prédication (heures du mois, statut, barre d'objectif,
 * puis année de service avec sa barre pour un pionnier permanent). Clic : ouvre l'onglet prédication.
 */
class MinistryWidgetProvider : SizedWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        val accent = WidgetUtils.accent(context, widgetData)
        fun s(key: String) = widgetData.getString(key, "") ?: ""
        fun pct(key: String) = (s(key).toFloatOrNull() ?: 0f) / 100f

        for (id in appWidgetIds) {
            // Taille adaptée à la hauteur réelle du widget : ce contenu est plus haut que les autres widgets
            // (mois + année), donc l'échelle peut descendre sous 1, et l'année passe à la trappe si la place manque.
            val (wDp, hDp) = WidgetUtils.sizeDp(appWidgetManager, id)
            val footerExtra = if (s("ministry_footer").isEmpty()) 0f else 18f
            // hauteurs de référence à l'échelle 1 : texte (qui s'adapte) + marges/barres (fixes)
            fun fit(withYear: Boolean): Float {
                val text = (if (withYear) 140f else 84f) + footerExtra
                val fixed = if (withYear) 95f else 65f
                return minOf(wDp / 180f, (hDp - fixed) / text)
            }
            var showYear = s("ministry_has_year") == "1"
            var sc = fit(showYear)
            if (showYear && sc < 0.75f) { showYear = false; sc = fit(false) }
            sc = sc.coerceIn(0.6f, 2.4f)
            val views = RemoteViews(context.packageName, R.layout.widget_ministry).apply {
                setTextViewText(R.id.widget_label, WidgetUtils.str(widgetData, "ministry_label", context.getString(R.string.w_head_ministry)))
                setTextViewText(R.id.widget_subtitle, s("ministry_month"))
                setTextViewText(R.id.widget_value1, WidgetUtils.str(widgetData, "ministry_hours_text", "0h00"))
                WidgetUtils.textOrHide(this, R.id.widget_status, s("ministry_status"))

                // Barre du mois (si objectif)
                if (s("ministry_has_month_bar") == "1") {
                    setViewVisibility(R.id.widget_bar_month, View.VISIBLE)
                    setImageViewBitmap(R.id.widget_bar_month, WidgetUtils.progressBitmap(context, pct("ministry_month_pct"), accent))
                    WidgetUtils.textOrHide(this, R.id.widget_goal_month, s("ministry_month_goal"))
                } else {
                    setViewVisibility(R.id.widget_bar_month, View.GONE)
                    setViewVisibility(R.id.widget_goal_month, View.GONE)
                }

                // Année de service (pionnier permanent)
                if (showYear) {
                    setViewVisibility(R.id.widget_year_block, View.VISIBLE)
                    setTextViewText(R.id.widget_year_label, s("ministry_year_label"))
                    setTextViewText(R.id.widget_year_hours, s("ministry_year_hours"))
                    setImageViewBitmap(R.id.widget_bar_year, WidgetUtils.progressBitmap(context, pct("ministry_year_pct"), accent))
                    setTextViewText(R.id.widget_goal_year, s("ministry_year_goal"))
                } else {
                    setViewVisibility(R.id.widget_year_block, View.GONE)
                }

                WidgetUtils.sp(this, R.id.widget_label, 11f, sc)
                WidgetUtils.sp(this, R.id.widget_subtitle, 11f, sc)
                WidgetUtils.sp(this, R.id.widget_value1, 28f, sc)
                WidgetUtils.sp(this, R.id.widget_status, 12f, sc)
                WidgetUtils.sp(this, R.id.widget_goal_month, 11f, sc)
                WidgetUtils.sp(this, R.id.widget_year_label, 11f, sc)
                WidgetUtils.sp(this, R.id.widget_year_hours, 18f, sc)
                WidgetUtils.sp(this, R.id.widget_goal_year, 11f, sc)
                WidgetUtils.sp(this, R.id.widget_footer, 12f, sc)
                WidgetUtils.textOrHide(this, R.id.widget_footer, s("ministry_footer"))
                WidgetUtils.tint(this, accent, intArrayOf(R.id.widget_label, R.id.widget_footer), intArrayOf())
                WidgetUtils.jwIcon(this, context, R.id.widget_icon, 0xE6AE, accent, 16f)
                WidgetUtils.refreshButton(this, context, R.id.widget_refresh, accent, id)
                setOnClickPendingIntent(R.id.widget_container, WidgetUtils.openAction(context, "ministry", id))
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
