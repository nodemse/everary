package nodemse.app.everary

import android.content.Context
import androidx.annotation.NonNull
import nodemse.app.everary.model.MethodResultWrapper
import nodemse.app.everary.model.UriToFile
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class UriToFileMethodHandler(context: Context) : MethodChannel.MethodCallHandler {
    private val model = UriToFile(context)

    override fun onMethodCall(@NonNull call: MethodCall, @NonNull result: MethodChannel.Result) {
        val wrappedResult = MethodResultWrapper(result)
        
        when (call.method) {
            "fromUri" -> {
                val uriString = call.argument<String>("uriString")
                model.fromUri(wrappedResult, uriString)
            }
            "clearTemporaryFiles" -> {
                model.clearTemporaryFiles(wrappedResult)
            }
            else -> {
                result.notImplemented()
            }
        }
    }
}