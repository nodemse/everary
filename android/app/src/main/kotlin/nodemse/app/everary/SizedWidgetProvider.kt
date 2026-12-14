package nodemse.app.everary

import android.appwidget.AppWidgetManager
import android.content.Context
import android.os.Bundle
import es.antonborri.home_widget.HomeWidgetProvider

/** Widget qui se redessine quand on le redimensionne (textes adaptés à la taille : tablette, grand widget). */
abstract class SizedWidgetProvider : HomeWidgetProvider() {
    override fun onAppWidgetOptionsChanged(context: Context, appWidgetManager: AppWidgetManager, appWidgetId: Int, newOptions: Bundle) {
        super.onAppWidgetOptionsChanged(context, appWidgetManager, appWidgetId, newOptions)
        onUpdate(context, appWidgetManager, intArrayOf(appWidgetId))
    }

    // À chaque affichage (ajout, mise à jour horaire, redémarrage…) on s'assure qu'un réaffichage est
    // programmé juste après minuit : le jour change même si l'app n'est jamais ouverte.
    // (Version à 3 arguments : les sous-classes redéfinissent celle à 4 arguments sans appeler super.)
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray) {
        WidgetUtils.scheduleMidnightRefresh(context)
        super.onUpdate(context, appWidgetManager, appWidgetIds)
    }
}
