package nodemse.app.everary

import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.res.Configuration
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.CalendarContract
import android.provider.OpenableColumns
import android.view.ActionMode
import android.view.Menu
import com.ryanheise.audioservice.AudioServiceFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileNotFoundException
import java.io.InputStream
import java.util.UUID
import java.util.concurrent.Executors

class MainActivity : AudioServiceFragmentActivity() {

    companion object {
        // ⚠️ Doit être identique à DeeplinkService.platform côté Dart
        private const val CHANNEL = "com.application.app/content_resolver"
        private const val SHARE_DIR = "shared_imports"
        private const val MAX_CACHE_AGE_MS = 24L * 60 * 60 * 1000
    }

    private var channel: MethodChannel? = null
    private val io = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    // Partages (SEND) reçus avant que Dart soit prêt (démarrage à froid) : on les met en file
    // et Dart les récupère via "getInitialShare" (pull), ce qui évite tout message perdu.
    private var dartReady = false
    private val pendingShares = mutableListOf<Map<String, String>>()
    private var isFreshLaunch = true

    override fun onCreate(savedInstanceState: Bundle?) {
        // Si l'activité est recréée (rotation, process tué…), l'Intent d'origine est rejoué
        // par Android : on ne doit PAS retraiter le partage une 2e fois.
        isFreshLaunch = savedInstanceState == null
        super.onCreate(savedInstanceState)
        cleanOldSharedFiles()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        flutterEngine.plugins.add(UriToFilePlugin())

        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).also { ch ->
            ch.setMethodCallHandler { call, result ->
                when (call.method) {
                    // Copie un content:// / file:// dans le cache (thread d'arrière-plan)
                    "getFilePathFromContentUri" -> {
                        val uriString = call.argument<String>("uri")
                        if (uriString.isNullOrEmpty()) {
                            result.error("BAD_ARGUMENT", "L'URI fournie est manquante ou nulle", null)
                        } else {
                            io.execute {
                                try {
                                    val copied = copyUriToCache(uriString)
                                    mainHandler.post { result.success(copied) }
                                } catch (e: Exception) {
                                    e.printStackTrace()
                                    mainHandler.post {
                                        result.error("COPY_FAILED", e.message ?: "Copie impossible", null)
                                    }
                                }
                            }
                        }
                    }

                    // Dart est prêt : on lui remet tout ce qui est arrivé avant lui
                    "getInitialShare" -> {
                        dartReady = true
                        val events = ArrayList(pendingShares)
                        pendingShares.clear()
                        result.success(events)
                    }

                    // Écran partagé ou fenêtre flottante : Android le sait mieux que la taille de la vue
                    "isInMultiWindowMode" -> result.success(
                        Build.VERSION.SDK_INT >= Build.VERSION_CODES.N && isInMultiWindowMode
                    )

                    // Ouvre l'agenda du téléphone avec un événement prérempli (aucune permission requise)
                    "insertEvent" -> {
                        val insert = Intent(Intent.ACTION_INSERT)
                            .setData(CalendarContract.Events.CONTENT_URI)
                            .putExtra(CalendarContract.Events.TITLE, call.argument<String>("title"))
                            .putExtra(CalendarContract.Events.EVENT_LOCATION, call.argument<String>("location"))
                            .putExtra(CalendarContract.EXTRA_EVENT_BEGIN_TIME, call.argument<Number>("begin")?.toLong())
                            .putExtra(CalendarContract.EXTRA_EVENT_END_TIME, call.argument<Number>("end")?.toLong())
                            .putExtra(CalendarContract.EXTRA_EVENT_ALL_DAY, call.argument<Boolean>("allDay") == true)
                        try {
                            startActivity(insert)
                            result.success(true)
                        } catch (e: ActivityNotFoundException) {
                            result.success(false)
                        }
                    }

                    // Partage un texte directement à une application précise (ex. NW Publisher)
                    "shareTextToPackage" -> {
                        val send = Intent(Intent.ACTION_SEND)
                            .setType("text/plain")
                            .setPackage(call.argument<String>("package"))
                            .putExtra(Intent.EXTRA_TEXT, call.argument<String>("text"))
                        try {
                            startActivity(send)
                            result.success(true)
                        } catch (e: ActivityNotFoundException) {
                            result.success(false)
                        }
                    }

                    else -> result.notImplemented()
                }
            }
        }

        // Démarrage à froid : partage (SEND) contenu dans l'Intent de lancement
        if (isFreshLaunch && !isLaunchedFromHistory(intent)) {
            pendingShares.addAll(extractShares(intent))
        }
    }

    override fun onMultiWindowModeChanged(isInMultiWindowMode: Boolean, newConfig: Configuration) {
        super.onMultiWindowModeChanged(isInMultiWindowMode, newConfig)
        channel?.invokeMethod("onMultiWindowChanged", isInMultiWindowMode)
    }

    // Appli déjà ouverte (singleTask) : nouvel Intent
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent) // app_links reçoit ici les ACTION_VIEW
        setIntent(intent)
        if (isLaunchedFromHistory(intent)) return

        val shares = extractShares(intent)
        if (shares.isEmpty()) return

        if (!dartReady) {
            pendingShares.addAll(shares)
            return
        }
        shares.forEach { share ->
            val method = if (share["type"] == "file") "onSharedFile" else "onSharedUrl"
            channel?.invokeMethod(method, share)
        }
    }

    override fun onDestroy() {
        channel?.setMethodCallHandler(null)
        channel = null
        io.shutdown()
        super.onDestroy()
    }

    // ───────────────────────── Menu de sélection de texte ─────────────────────────
    // Masque les entrées ajoutées par Android/Google ("Demander à Gemini", "Lire à voix haute"…).
    // Ce sont des ACTION_PROCESS_TEXT. Copier, Tout sélectionner et les entrées perso du plugin
    // (Rechercher / Traduire) n'en font pas partie et restent donc visibles.

    override fun onActionModeStarted(mode: ActionMode?) {
        super.onActionModeStarted(mode)
        mode?.menu?.let { hideProcessTextItems(it) }
    }

    private fun hideProcessTextItems(menu: Menu) {
        for (i in 0 until menu.size()) {
            val item = menu.getItem(i)
            if (item.intent?.action == Intent.ACTION_PROCESS_TEXT) {
                item.isVisible = false
                item.isEnabled = false
            }
        }
    }

    // ───────────────────────── Partages (ACTION_SEND) ─────────────────────────
    // Les ACTION_VIEW (liens jw.org + fichiers ouverts) restent gérés par app_links.

    private fun isLaunchedFromHistory(intent: Intent?): Boolean =
        intent != null && (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY) != 0

    private fun extractShares(intent: Intent?): List<Map<String, String>> {
        if (intent == null || intent.action != Intent.ACTION_SEND) return emptyList()

        // Fichier partagé (priorité sur le texte : WhatsApp ajoute parfois une légende)
        val stream: Uri? = getStreamUri(intent) ?: intent.clipData?.takeIf { it.itemCount > 0 }?.getItemAt(0)?.uri
        if (stream != null) {
            return listOf(mapOf("type" to "file", "uri" to stream.toString()))
        }

        val text = intent.getStringExtra(Intent.EXTRA_TEXT)
        if (!text.isNullOrBlank()) {
            return listOf(mapOf("type" to "url", "url" to text))
        }
        return emptyList()
    }

    @Suppress("DEPRECATION")
    private fun getStreamUri(intent: Intent): Uri? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
        } else {
            intent.getParcelableExtra(Intent.EXTRA_STREAM) as? Uri
        }

    // ───────────────────────── Copie vers le cache ─────────────────────────

    /** Retourne {"path": chemin absolu, "name": nom d'origine} */
    private fun copyUriToCache(uriString: String): Map<String, String> {
        val uri = Uri.parse(uriString)
        val name = sanitizeFileName(resolveDisplayName(uri) ?: "shared_file")

        val dir = File(cacheDir, "$SHARE_DIR/${UUID.randomUUID()}").apply { mkdirs() }
        val outFile = File(dir, name)

        openStream(uri).use { input ->
            outFile.outputStream().use { output -> input.copyTo(output, 64 * 1024) }
        }
        return mapOf("path" to outFile.absolutePath, "name" to name)
    }

    /** AssetFileDescriptor en "r" : force les providers distants (Xiaomi Mirror…) à streamer. */
    private fun openStream(uri: Uri): InputStream {
        val afd = try {
            contentResolver.openAssetFileDescriptor(uri, "r")
        } catch (e: Exception) {
            null
        }
        return afd?.createInputStream()
            ?: contentResolver.openInputStream(uri)
            ?: throw FileNotFoundException("Flux introuvable pour $uri")
    }

    private fun resolveDisplayName(uri: Uri): String? {
        if (uri.scheme == "file") return uri.path?.let { File(it).name }
        try {
            contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use { c ->
                if (c.moveToFirst()) {
                    val idx = c.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                    if (idx >= 0) {
                        val n = c.getString(idx)
                        if (!n.isNullOrBlank()) return n
                    }
                }
            }
        } catch (_: Exception) {
        }
        return uri.lastPathSegment?.substringAfterLast('/')?.takeIf { it.isNotBlank() }
    }

    private fun sanitizeFileName(name: String): String {
        val cleaned = name.replace(Regex("[\\\\/:*?\"<>|\\p{Cntrl}]"), "_").trim()
        // takeLast : on garde toujours l'extension en cas de nom trop long
        return cleaned.takeLast(120).ifBlank { "shared_file" }
    }

    private fun cleanOldSharedFiles() {
        io.execute {
            try {
                val now = System.currentTimeMillis()
                File(cacheDir, SHARE_DIR).listFiles()?.forEach {
                    if (now - it.lastModified() > MAX_CACHE_AGE_MS) it.deleteRecursively()
                }
            } catch (_: Exception) {
            }
        }
    }

    // ───────────────────────── Écran ─────────────────────────

    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        requestHighRefreshRate()
    }

    private fun requestHighRefreshRate() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val display = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                display ?: return
            } else {
                @Suppress("DEPRECATION")
                windowManager.defaultDisplay
            }

            val highestMode = display.supportedModes.maxByOrNull { it.refreshRate } ?: return
            window.attributes = window.attributes.also { params ->
                params.preferredDisplayModeId = highestMode.modeId
            }
        }
    }
}