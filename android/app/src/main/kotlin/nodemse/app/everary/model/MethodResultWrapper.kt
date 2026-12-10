package nodemse.app.everary.model

import android.os.Handler
import android.os.Looper
import androidx.annotation.NonNull
import androidx.annotation.Nullable
import io.flutter.plugin.common.MethodChannel

class MethodResultWrapper(result: MethodChannel.Result) : MethodChannel.Result {
    private val globalResult: MethodChannel.Result = result
    private val handler: Handler = Handler(Looper.getMainLooper())

    override fun success(@Nullable result: Any?) {
        handler.post {
            globalResult.success(result)
        }
    }

    override fun error(@NonNull errorCode: String, @Nullable errorMessage: String?, @Nullable errorDetails: Any?) {
        handler.post {
            globalResult.error(errorCode, errorMessage, errorDetails)
        }
    }

    override fun notImplemented() {
        handler.post {
            globalResult.notImplemented()
        }
    }
}