package app.nodemse.everary

import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

open class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // « Nouvelle fenêtre » : une seconde fenêtre de l'application, ouverte sur le lien donné
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.nodemse.everary/window")
            .setMethodCallHandler { call, result ->
                if (call.method == "open") {
                    val intent = Intent(this, WindowActivity::class.java).apply {
                        val link = call.argument<String>("link")
                        if (!link.isNullOrEmpty()) {
                            action = Intent.ACTION_VIEW
                            data = Uri.parse(link)
                        }
                        addFlags(
                            Intent.FLAG_ACTIVITY_NEW_TASK or
                                Intent.FLAG_ACTIVITY_NEW_DOCUMENT or
                                Intent.FLAG_ACTIVITY_MULTIPLE_TASK or
                                Intent.FLAG_ACTIVITY_LAUNCH_ADJACENT
                        )
                    }
                    startActivity(intent)
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }
}

/** Les fenêtres supplémentaires : plusieurs peuvent être ouvertes, à la différence de la principale. */
class WindowActivity : MainActivity()
