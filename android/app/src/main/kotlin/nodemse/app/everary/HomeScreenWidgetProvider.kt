package nodemse.app.everary

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

class HomeScreenWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        for (appWidgetId in appWidgetIds) {
            // Si ce widget n'a pas encore ses propres données → consommer le pending
            val hasOwnData = widgetData.contains("widget_title_$appWidgetId")
            if (!hasOwnData) {
                val pendingTitle = widgetData.getString("pending_title", null)
                val pendingImage = widgetData.getString("pending_image", null)
                val pendingLink  = widgetData.getString("pending_link", null)

                if (pendingTitle != null) {
                    widgetData.edit()
                        .putString("widget_title_$appWidgetId", pendingTitle)
                        .putString("widget_image_$appWidgetId", pendingImage ?: "")
                        .putString("widget_link_$appWidgetId",  pendingLink  ?: "")
                        // Effacer le pending une fois consommé
                        .remove("pending_title")
                        .remove("pending_image")
                        .remove("pending_link")
                        .apply()
                }
            }

            val title     = widgetData.getString("widget_title_$appWidgetId", "Publication") ?: "Publication"
            val imagePath = widgetData.getString("widget_image_$appWidgetId", "") ?: ""
            val link      = widgetData.getString("widget_link_$appWidgetId",  "") ?: ""

            val views = RemoteViews(context.packageName, R.layout.widget_layout).apply {
                setTextViewText(R.id.widget_title, title)

                if (imagePath.isNotEmpty()) {
                    val bitmap: Bitmap? = BitmapFactory.decodeFile(imagePath)
                    if (bitmap != null) setImageViewBitmap(R.id.widget_image, bitmap)
                }

                if (link.isNotEmpty()) {
                    val intent = Intent(Intent.ACTION_VIEW, Uri.parse(link)).apply {
                        setPackage(context.packageName)
                        flags = Intent.FLAG_ACTIVITY_NEW_TASK
                    }
                    val pendingIntent = PendingIntent.getActivity(
                        context, appWidgetId, intent,
                        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                    )
                    setOnClickPendingIntent(R.id.widget_container, pendingIntent)
                }
            }

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        super.onDeleted(context, appWidgetIds)
        // Nettoyer les données quand un widget est supprimé
        val prefs = context.getSharedPreferences("HomeWidgetPreferences", Context.MODE_PRIVATE)
        appWidgetIds.forEach { id ->
            prefs.edit()
                .remove("widget_title_$id")
                .remove("widget_image_$id")
                .remove("widget_link_$id")
                .apply()
        }
    }
}