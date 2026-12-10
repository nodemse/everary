package nodemse.app.everary

import android.content.Context
import androidx.annotation.NonNull
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/** UriToFilePlugin */
class UriToFilePlugin : FlutterPlugin {
    private val methodChannelName = "org.noam.uritofile/getFileFromUri"
    private var methodChannel: MethodChannel? = null

    override fun onAttachedToEngine(@NonNull flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        setupMethodChannel(
            flutterPluginBinding.applicationContext,
            flutterPluginBinding.binaryMessenger
        )
    }

    override fun onDetachedFromEngine(@NonNull binding: FlutterPlugin.FlutterPluginBinding) {
        destroyMethodChannel()
    }

    private fun setupMethodChannel(context: Context, binaryMessenger: BinaryMessenger) {
        methodChannel = MethodChannel(binaryMessenger, methodChannelName).apply {
            setMethodCallHandler(UriToFileMethodHandler(context))
        }
    }

    private fun destroyMethodChannel() {
        methodChannel?.setMethodCallHandler(null)
        methodChannel = null
    }
}