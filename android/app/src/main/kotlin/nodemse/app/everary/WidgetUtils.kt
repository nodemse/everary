package nodemse.app.everary

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.graphics.RectF
import android.graphics.Typeface
import android.text.Layout
import android.text.StaticLayout
import android.text.TextPaint
import android.text.TextUtils
import android.os.Bundle
import android.util.TypedValue
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import java.util.Calendar

/**
 * Outils communs à tous les widgets.
 *
 * Toutes les données viennent de Flutter (HomeWidget.saveWidgetData) : textes déjà traduits dans
 * la langue de l'app, couleur d'accent de l'app, modèles de compte à rebours. Ici on ne fait que
 * les afficher (et recalculer ce qui change tout seul : les jours restants).
 */
object WidgetUtils {
    private const val DEFAULT_ACCENT_LIGHT = "#4A6DA7"
    private const val DEFAULT_ACCENT_DARK = "#9FB9E3"

    /** Rayon des coins (dp) : identique à widget_background.xml. */
    private const val CORNER_DP = 24f

    fun isDark(context: Context): Boolean =
        (context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK) ==
            Configuration.UI_MODE_NIGHT_YES

    /** Texte enregistré par Flutter, ou [fallback] s'il est absent / vide. */
    fun str(prefs: SharedPreferences, key: String, fallback: String): String {
        val v = prefs.getString(key, null)
        return if (v.isNullOrEmpty()) fallback else v
    }

    /** Couleur d'accent de l'app (Flutter : "#RRGGBB"), selon le thème clair / sombre du téléphone. */
    fun accent(context: Context, prefs: SharedPreferences): Int {
        val dark = isDark(context)
        val raw = prefs.getString(if (dark) "accent_dark" else "accent_light", null)
        return try {
            Color.parseColor(raw ?: if (dark) DEFAULT_ACCENT_DARK else DEFAULT_ACCENT_LIGHT)
        } catch (e: IllegalArgumentException) {
            Color.parseColor(if (dark) DEFAULT_ACCENT_DARK else DEFAULT_ACCENT_LIGHT)
        }
    }

    /** Applique la couleur d'accent aux textes et icônes donnés. */
    fun tint(views: RemoteViews, color: Int, texts: IntArray, icons: IntArray) {
        texts.forEach { views.setTextColor(it, color) }
        icons.forEach { views.setInt(it, "setColorFilter", color) }
    }

    /** Affiche [text] dans la vue, ou la masque s'il est vide. */
    fun textOrHide(views: RemoteViews, viewId: Int, text: String) {
        if (text.isEmpty()) {
            views.setViewVisibility(viewId, View.GONE)
        } else {
            views.setViewVisibility(viewId, View.VISIBLE)
            views.setTextViewText(viewId, text)
        }
    }

    /** Ouvre l'app sur everary://widget/<action> (géré par DeeplinkService côté Flutter). */
    fun openAction(context: Context, action: String, requestCode: Int): PendingIntent =
        openUri(context, "everary://widget/$action", requestCode)

    fun openUri(context: Context, uri: String, requestCode: Int): PendingIntent {
        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(uri)).apply {
            setPackage(context.packageName)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        return PendingIntent.getActivity(
            context, requestCode, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    /** Date du jour au format yyyyMMdd (clé des textes à venir envoyés par Flutter). */
    fun todayKey(): String {
        val c = Calendar.getInstance()
        return String.format(java.util.Locale.ROOT, "%04d%02d%02d", c.get(Calendar.YEAR), c.get(Calendar.MONTH) + 1, c.get(Calendar.DAY_OF_MONTH))
    }

    /**
     * Programme un réaffichage de TOUS les widgets juste après le prochain minuit. Se ré-arme à chaque
     * réaffichage. C'est le filet de sécurité de DATE_CHANGED (que certains constructeurs bloquent quand l'app
     * est en arrière-plan) : sans app ouverte, le jour, le texte du jour et les compte à rebours changent quand même.
     * Alarme inexacte (setAndAllowWhileIdle) : aucune permission « alarme exacte » nécessaire.
     */
    fun scheduleMidnightRefresh(context: Context) {
        try {
            val alarms = context.getSystemService(Context.ALARM_SERVICE) as android.app.AlarmManager
            val next = Calendar.getInstance().apply {
                add(Calendar.DAY_OF_YEAR, 1)
                set(Calendar.HOUR_OF_DAY, 0); set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 5); set(Calendar.MILLISECOND, 0)
            }.timeInMillis
            val intent = Intent(context, WidgetRefreshReceiver::class.java).setAction(WidgetRefreshReceiver.ACTION_REFRESH)
            val pending = PendingIntent.getBroadcast(
                context, 91000, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            alarms.setAndAllowWhileIdle(android.app.AlarmManager.RTC, next, pending)
        } catch (e: Exception) {
            // Best-effort : le rafraîchissement horaire (updatePeriodMillis) reste actif
        }
    }

    /** Nombre de jours (calendaires) entre aujourd'hui et [targetMillis]. Négatif = passé. */
    fun daysUntil(targetMillis: Long): Int {
        fun midnight(ms: Long): Long = Calendar.getInstance().apply {
            timeInMillis = ms
            set(Calendar.HOUR_OF_DAY, 0); set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0); set(Calendar.MILLISECOND, 0)
        }.timeInMillis
        // Arrondi : absorbe les changements d'heure (journées de 23 h / 25 h)
        return Math.round((midnight(targetMillis) - midnight(System.currentTimeMillis())) / 86_400_000.0).toInt()
    }

    /**
     * Compte à rebours recalculé à chaque affichage (le widget reste juste sans que l'app tourne).
     * Les modèles (déjà traduits) sont "<prefix>_tpl_today" et "<prefix>_tpl_days" (contient {days}).
     */
    fun countdown(prefs: SharedPreferences, prefix: String, targetMillis: Long?): String {
        if (targetMillis == null) return ""
        val days = daysUntil(targetMillis)
        return when {
            days < 0 -> ""
            days == 0 -> prefs.getString("${prefix}_tpl_today", "") ?: ""
            else -> (prefs.getString("${prefix}_tpl_days", "") ?: "").replace("{days}", days.toString())
        }
    }

    /** Long enregistré en texte par Flutter (évite tout problème de type côté plugin). */
    fun millis(prefs: SharedPreferences, key: String): Long? = prefs.getString(key, null)?.toLongOrNull()

    /**
     * Lit une image du disque en la réduisant (la taille d'un RemoteViews est limitée par Binder :
     * une grande couverture ferait planter le widget) et en arrondissant les coins.
     */
    fun loadRoundedBitmap(context: Context, path: String, maxSidePx: Int = 400): Bitmap? {
        if (path.isEmpty()) return null
        return try {
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeFile(path, bounds)
            if (bounds.outWidth <= 0 || bounds.outHeight <= 0) return null

            var sample = 1
            while (bounds.outWidth / (sample * 2) >= maxSidePx && bounds.outHeight / (sample * 2) >= maxSidePx) sample *= 2
            val src = BitmapFactory.decodeFile(path, BitmapFactory.Options().apply { inSampleSize = sample }) ?: return null

            val radius = CORNER_DP * context.resources.displayMetrics.density
            val out = Bitmap.createBitmap(src.width, src.height, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(out)
            val paint = Paint(Paint.ANTI_ALIAS_FLAG)
            canvas.drawRoundRect(RectF(0f, 0f, src.width.toFloat(), src.height.toFloat()), radius, radius, paint)
            paint.xfermode = PorterDuffXfermode(PorterDuff.Mode.SRC_IN)
            canvas.drawBitmap(src, 0f, 0f, paint)
            if (src !== out) src.recycle()
            out
        } catch (e: Exception) {
            null
        } catch (e: OutOfMemoryError) {
            null
        }
    }

    private var jwTypeface: Typeface? = null

    /** Taille du widget en dp (largeur, hauteur) selon l'espace réellement alloué par le lanceur. */
    fun sizeDp(manager: AppWidgetManager, id: Int): Pair<Int, Int> {
        val o: Bundle = manager.getAppWidgetOptions(id)
        val w = maxOf(o.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0), o.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH, 0))
        val h = maxOf(o.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, 0), o.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0))
        return Pair(if (w > 0) w else 180, if (h > 0) h else 110)
    }

    /** Facteur d'agrandissement des textes : 1 sur un petit widget (3x2), jusqu'à 2,4 sur tablette. */
    fun scale(manager: AppWidgetManager, id: Int): Float {
        val (w, h) = sizeDp(manager, id)
        return minOf(w / 180f, h / 110f).coerceIn(1f, 2.4f)
    }


    private var textTypeface: Typeface? = null

    /** Police Wt-ClearText italique (celle de l'app : asset Flutter, sinon la ressource, sinon serif italique). */
    private fun clearTextItalic(context: Context): Typeface {
        textTypeface?.let { return it }
        val face = try {
            Typeface.createFromAsset(context.assets, "flutter_assets/assets/fonts/Wt-ClearText-MediumItalic.ttf")
        } catch (e: Exception) {
            try { context.resources.getFont(R.font.wt_cleartext_italic) } catch (e2: Exception) { Typeface.create(Typeface.SERIF, Typeface.ITALIC) }
        }
        textTypeface = face
        return face
    }

    /**
     * Texte dessiné en image avec la VRAIE police de l'app, à la plus grande taille (entre [minSp] et [maxSp])
     * qui tient ENTIÈREMENT dans [boxWdp] x [boxHdp] : plus de texte coupé ni de police de remplacement du lanceur.
     */
    fun fittedTextBitmap(context: Context, text: String, boxWdp: Int, boxHdp: Int, maxSp: Float, minSp: Float, color: Int): Bitmap? {
        if (text.isEmpty() || boxWdp < 20 || boxHdp < 14) return null
        val density = context.resources.displayMetrics.density
        // Taille limitée (un RemoteViews a une limite mémoire pour ses images)
        val k = minOf(1f, 900f / (maxOf(boxWdp, boxHdp) * density))
        val w = (boxWdp * density * k).toInt().coerceAtLeast(20)
        val h = (boxHdp * density * k).toInt().coerceAtLeast(14)
        val fontScale = context.resources.configuration.fontScale
        val face = clearTextItalic(context)

        fun layoutFor(sizeSp: Float, maxLines: Int = Int.MAX_VALUE): StaticLayout {
            val paint = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
                typeface = face
                this.color = color
                textSize = sizeSp * density * fontScale * k
            }
            return StaticLayout.Builder.obtain(text, 0, text.length, paint, w)
                .setAlignment(Layout.Alignment.ALIGN_NORMAL)
                .setMaxLines(maxLines)
                .setEllipsize(if (maxLines == Int.MAX_VALUE) null else TextUtils.TruncateAt.END)
                .build()
        }

        // Recherche dichotomique de la plus grande taille qui tient
        var lo = minSp
        var hi = maxOf(maxSp, minSp)
        var best = minSp
        repeat(10) {
            val mid = (lo + hi) / 2f
            if (layoutFor(mid).height <= h) { best = mid; lo = mid } else { hi = mid }
        }
        var layout = layoutFor(best)
        if (layout.height > h) {
            // Même à la taille minimale ça déborde : on garde des lignes entières, la dernière se termine par « … »
            val lineH = layout.height / maxOf(1, layout.lineCount).toFloat()
            layout = layoutFor(minSp, maxOf(1, (h / lineH).toInt()))
        }

        return try {
            val out = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
            val canvas = Canvas(out)
            canvas.translate(0f, maxOf(0f, (h - layout.height) / 2f)) // centré verticalement
            layout.draw(canvas)
            out
        } catch (e: OutOfMemoryError) {
            null
        }
    }

    /**
     * Affiche [text] dans le widget : en image ajustée à la place disponible ([imgId]) ; si l'image est impossible,
     * repli sur le TextView normal ([textId]).
     */
    fun showFittedText(
        views: RemoteViews, context: Context, textId: Int, imgId: Int, text: String,
        widthDp: Int, heightDp: Int, hasReference: Boolean, scale: Float, color: Int
    ) {
        // Place réelle : largeur - marges (16 dp x 2), hauteur - marges - en-tête - référence - petits espaces
        val boxW = widthDp - 32
        val boxH = heightDp - 32 - 18 - (if (hasReference) 18 else 0) - 12
        val bmp = fittedTextBitmap(context, text, boxW, boxH, 17f * scale, 9f, color)
        if (bmp != null) {
            views.setImageViewBitmap(imgId, bmp)
            views.setViewVisibility(imgId, View.VISIBLE)
            views.setViewVisibility(textId, View.GONE)
        } else {
            views.setTextViewText(textId, text)
            views.setViewVisibility(textId, View.VISIBLE)
            views.setViewVisibility(imgId, View.GONE)
        }
    }

    /** Taille de texte de base [baseSp] multipliée par [scale]. */
    fun sp(views: RemoteViews, viewId: Int, baseSp: Float, scale: Float) {
        views.setTextViewTextSize(viewId, TypedValue.COMPLEX_UNIT_SP, baseSp * scale)
    }

    private fun jwFont(context: Context): Typeface? {
        jwTypeface?.let { return it }
        return try {
            Typeface.createFromAsset(context.assets, "flutter_assets/assets/fonts/jw-icons-all.ttf").also { jwTypeface = it }
        } catch (e: Exception) {
            null
        }
    }

    /** Dessine un glyphe de la police d'icônes JW (code Unicode, ex. 0xE67B) dans une image colorée. */
    fun jwIconBitmap(context: Context, codePoint: Int, color: Int, sizeDp: Float = 20f): Bitmap? {
        val face = jwFont(context) ?: return null
        val px = (sizeDp * context.resources.displayMetrics.density).toInt().coerceAtLeast(16)
        val bmp = Bitmap.createBitmap(px, px, Bitmap.Config.ARGB_8888)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            typeface = face
            this.color = color
            textSize = px * 0.92f
            textAlign = Paint.Align.CENTER
        }
        val metrics = paint.fontMetrics
        val y = px / 2f - (metrics.ascent + metrics.descent) / 2f
        Canvas(bmp).drawText(String(Character.toChars(codePoint)), px / 2f, y, paint)
        return bmp
    }

    /**
     * Couverture de secours (document sans image) : fond gris à coins arrondis, avec l'icône
     * JwIcons.document_text (0xE6F6) blanche au centre. Même taille/arrondi que [composeCover].
     */
    fun placeholderCover(context: Context, widthDp: Int, heightDp: Int): Bitmap {
        val density = context.resources.displayMetrics.density
        val k = minOf(1f, 700f / (maxOf(widthDp, heightDp) * density))
        val w = (widthDp * density * k).toInt().coerceAtLeast(40)
        val h = (heightDp * density * k).toInt().coerceAtLeast(40)
        val radius = CORNER_DP * density * k
        val out = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(out)
        val bg = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = if (isDark(context)) Color.rgb(0x4F, 0x4F, 0x4F) else Color.rgb(0x8E, 0x8E, 0x8E)
        }
        canvas.drawRoundRect(RectF(0f, 0f, w.toFloat(), h.toFloat()), radius, radius, bg)
        // Icône centrée (~40 % du plus petit côté)
        val iconPx = minOf(w, h) * 0.4f
        jwIconBitmap(context, 0xE6F6, Color.WHITE, iconPx / density)?.let {
            canvas.drawBitmap(it, (w - it.width) / 2f, (h - it.height) / 2f, Paint(Paint.FILTER_BITMAP_FLAG))
        }
        return out
    }

    /** Remplace l'icône d'une ImageView par un glyphe JW (l'icône vectorielle reste en secours). */
    fun jwIcon(views: RemoteViews, context: Context, viewId: Int, codePoint: Int, color: Int, sizeDp: Float = 20f) {
        jwIconBitmap(context, codePoint, color, sizeDp)?.let { views.setImageViewBitmap(viewId, it) }
    }

    /** Barre de progression arrondie (image : fonctionne avec toutes les couleurs d'accent et versions d'Android). */
    fun progressBitmap(context: Context, progress: Float, color: Int): Bitmap {
        val w = 720
        val h = 24
        val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bmp)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        val r = h / 2f
        // Piste : gris translucide, comme la barre de la page Prédication
        paint.color = if (isDark(context)) Color.argb(60, 255, 255, 255) else Color.argb(50, 0, 0, 0)
        canvas.drawRoundRect(RectF(0f, 0f, w.toFloat(), h.toFloat()), r, r, paint)
        val filled = (w * progress.coerceIn(0f, 1f))
        if (filled > 0f) {
            paint.color = color
            canvas.drawRoundRect(RectF(0f, 0f, maxOf(filled, h.toFloat()), h.toFloat()), r, r, paint)
        }
        return bmp
    }

    /** Icône « actualiser » (JwIcons.arrow_circular_right) : un appui réaffiche le widget. */
    fun refreshButton(views: RemoteViews, context: Context, viewId: Int, color: Int, requestCode: Int) {
        jwIcon(views, context, viewId, 0xE618, color, 18f)
        val intent = Intent(context, WidgetRefreshReceiver::class.java).setAction(WidgetRefreshReceiver.ACTION_REFRESH)
        views.setOnClickPendingIntent(
            viewId,
            PendingIntent.getBroadcast(context, 90000 + requestCode, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
        )
    }

    private fun decode(path: String, targetSidePx: Int): Bitmap? {
        if (path.isEmpty()) return null
        return try {
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeFile(path, bounds)
            if (bounds.outWidth <= 0 || bounds.outHeight <= 0) return null
            var sample = 1
            while (bounds.outWidth / (sample * 2) >= targetSidePx && bounds.outHeight / (sample * 2) >= targetSidePx) sample *= 2
            BitmapFactory.decodeFile(path, BitmapFactory.Options().apply { inSampleSize = sample })
        } catch (e: Exception) {
            null
        } catch (e: OutOfMemoryError) {
            null
        }
    }

    /**
     * Couverture composée à la taille EXACTE du widget, coins arrondis identiques au fond (24 dp) :
     *  - widget rectangulaire et image paysage/portrait (lsr/pnr) disponible : image recadrée plein cadre ;
     *  - sinon : image carrée entière, centrée, sur un fond flou et assombri (comme les tuiles du nouveau design).
     */
    fun composeCover(context: Context, wideImagePath: String, squareImagePath: String, widthDp: Int, heightDp: Int): Bitmap? {
        val density = context.resources.displayMetrics.density
        // Taille limitée (un RemoteViews a une limite mémoire pour ses images)
        val k = minOf(1f, 700f / (maxOf(widthDp, heightDp) * density))
        val w = (widthDp * density * k).toInt().coerceAtLeast(40)
        val h = (heightDp * density * k).toInt().coerceAtLeast(40)
        val radius = CORNER_DP * density * k

        val wide = decode(wideImagePath, maxOf(w, h))
        val square = decode(squareImagePath, maxOf(w, h))
        if (wide == null && square == null) return null

        val out = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(out)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
        val full = RectF(0f, 0f, w.toFloat(), h.toFloat())

        // Découpe tout le dessin dans un rectangle arrondi
        val layer = canvas.saveLayer(full, null)
        canvas.drawRoundRect(full, radius, radius, Paint(Paint.ANTI_ALIAS_FLAG))
        val clip = Paint().apply { xfermode = PorterDuffXfermode(PorterDuff.Mode.SRC_IN) }
        val inner = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val ic = Canvas(inner)

        fun drawCover(src: Bitmap) { // centerCrop
            val scale = maxOf(w / src.width.toFloat(), h / src.height.toFloat())
            val dw = src.width * scale; val dh = src.height * scale
            ic.drawBitmap(src, null, RectF((w - dw) / 2f, (h - dh) / 2f, (w + dw) / 2f, (h + dh) / 2f), paint)
        }

        val aspect = w / h.toFloat()
        if (wide != null && aspect >= 1.25f) {
            drawCover(wide)
        } else {
            val base = square ?: wide!!
            // Fond : même image réduite très petit puis agrandie = flou, assombri
            val tiny = Bitmap.createScaledBitmap(base, 24, maxOf(1, (24 * base.height / base.width.toFloat()).toInt()), true)
            drawCover(tiny)
            ic.drawColor(Color.argb(115, 0, 0, 0))
            // Image entière, centrée, coins arrondis
            val side = minOf(w, h) * 0.86f
            val scale = minOf(side / base.width, side / base.height)
            val dw = base.width * scale; val dh = base.height * scale
            val rect = RectF((w - dw) / 2f, (h - dh) / 2f, (w + dw) / 2f, (h + dh) / 2f)
            val l2 = ic.saveLayer(rect, null)
            ic.drawRoundRect(rect, radius * 0.5f, radius * 0.5f, Paint(Paint.ANTI_ALIAS_FLAG))
            ic.drawBitmap(base, null, rect, Paint(Paint.FILTER_BITMAP_FLAG).apply { xfermode = PorterDuffXfermode(PorterDuff.Mode.SRC_IN) })
            ic.restoreToCount(l2)
        }
        canvas.drawBitmap(inner, 0f, 0f, clip)
        canvas.restoreToCount(layer)
        return out
    }

    /** Rafraîchit tous les widgets d'un provider (ex. après un changement de thème). */
    fun updateAll(context: Context, providerClass: Class<*>) {
        val manager = AppWidgetManager.getInstance(context)
        val ids = manager.getAppWidgetIds(android.content.ComponentName(context, providerClass))
        if (ids.isNotEmpty()) {
            context.sendBroadcast(Intent(AppWidgetManager.ACTION_APPWIDGET_UPDATE).apply {
                setClass(context, providerClass)
                putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
            })
        }
    }
}
