package nodemse.app.everary

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Réaffiche tous les widgets : au changement de jour / d'heure / de fuseau, au redémarrage,
 * après une mise à jour de l'app, et quand on appuie sur l'icône d'actualisation d'un widget.
 * (les « Dans N jours » sont recalculés ici sans ouvrir l'app.)
 */
class WidgetRefreshReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        // Prochain minuit (l'alarme ne se répète pas toute seule)
        WidgetUtils.scheduleMidnightRefresh(context)
        listOf<Class<*>>(
            HomeScreenWidgetProvider::class.java, DailyTextWidgetProvider::class.java,
            MeetingWidgetProvider::class.java, MinistryWidgetProvider::class.java,
            MemorialWidgetProvider::class.java, YearTextWidgetProvider::class.java,
            QuickOpenWidgetProvider::class.java, VisitsWidgetProvider::class.java,
            StudiesWidgetProvider::class.java, ReadingWidgetProvider::class.java
        ).forEach { WidgetUtils.updateAll(context, it) }
    }

    companion object {
        const val ACTION_REFRESH = "nodemse.app.everary.WIDGET_REFRESH"
    }
}
