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
}
