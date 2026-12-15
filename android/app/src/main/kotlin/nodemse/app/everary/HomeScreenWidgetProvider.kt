package nodemse.app.everary

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

/**
 * Widget « Publication » : couverture arrondie + titre. Chaque widget garde SES données
 * (widget_*_<id>) : l'app dépose d'abord pending_* puis demande l'épinglage ; le 1er onUpdate
 * du nouveau widget les récupère.
 */
class HomeScreenWidgetProvider : SizedWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        for (id in appWidgetIds) {
            // Ce widget n'a pas encore ses données : il consomme celles en attente
            if (!widgetData.contains("widget_title_$id")) {
                val pendingTitle = widgetData.getString("pending_title", null)
                if (pendingTitle != null) {
                    widgetData.edit()
                        .putString("widget_title_$id", pendingTitle)
                        .putString("widget_image_$id", widgetData.getString("pending_image", "") ?: "")
                        .putString("widget_wide_$id", widgetData.getString("pending_wide", "") ?: "")
                        .putString("widget_link_$id", widgetData.getString("pending_link", "") ?: "")
                        .remove("pending_title").remove("pending_image").remove("pending_wide").remove("pending_link")
                        .apply()
                }
            }

            val title = widgetData.getString("widget_title_$id", "") ?: ""
            val image = widgetData.getString("widget_image_$id", "") ?: ""
            val wide = widgetData.getString("widget_wide_$id", "") ?: ""
            val link = widgetData.getString("widget_link_$id", "") ?: ""
            val (wDp, hDp) = WidgetUtils.sizeDp(appWidgetManager, id)

            val views = RemoteViews(context.packageName, R.layout.widget_layout).apply {
                setTextViewText(R.id.widget_title, title.ifEmpty { context.getString(R.string.widget_publication_label) })
                // Petit widget (1x1) : la couverture seule, sans titre (illisible à cette taille)
                val tiny = wDp < 100 || hDp < 100
                setViewVisibility(R.id.widget_title, if (tiny) android.view.View.GONE else android.view.View.VISIBLE)
                setViewVisibility(R.id.widget_gradient, if (tiny) android.view.View.GONE else android.view.View.VISIBLE)

                // Image à la taille du widget : paysage plein cadre, sinon carré centré sur fond flou
                val bitmap = WidgetUtils.composeCover(context, wide, image, wDp, hDp)
                    ?: WidgetUtils.loadRoundedBitmap(context, image)
                    // Pas d'image : fond gris + icône document au centre
                    ?: WidgetUtils.placeholderCover(context, wDp, hDp)
                setImageViewBitmap(R.id.widget_image, bitmap)

                // Lien jw.org (finder) : déjà géré par l'app ; sinon on ouvre simplement l'app
                val pending = if (link.isNotEmpty()) WidgetUtils.openUri(context, link, id)
                else WidgetUtils.openAction(context, "home", id)
                setOnClickPendingIntent(R.id.widget_container, pending)
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        super.onDeleted(context, appWidgetIds)
        // Données propres à chaque widget : on les supprime avec lui
        val prefs = context.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE)
        val edit = prefs.edit()
        appWidgetIds.forEach { id ->
            edit.remove("widget_title_$id").remove("widget_image_$id").remove("widget_wide_$id").remove("widget_link_$id")
        }
        edit.apply()
    }
}
