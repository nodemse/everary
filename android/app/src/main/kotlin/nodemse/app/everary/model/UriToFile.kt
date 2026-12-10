package nodemse.app.everary.model

import android.content.ContentResolver
import android.content.Context
import android.content.Intent
import android.database.Cursor
import android.net.Uri
import android.provider.OpenableColumns
import android.util.Log
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.io.IOException
import java.io.InputStream
import java.util.Random
import java.util.UUID
import java.util.concurrent.Callable
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

class UriToFile(private val context: Context) {

    fun fromUri(result: MethodChannel.Result, uriString: String?) {
        try {
            if (uriString != null) {
                val uri = parseUri(uriString)
                if (uri != null) {
                    val scheme = uri.scheme
                    if (scheme != null && scheme == ContentResolver.SCHEME_CONTENT) {
                        
                        // AJOUT CRUCIAL : Demander explicitement les droits de lecture pour cet URI de Drag & Drop
                        try {
                            context.contentResolver.takePersistableUriPermission(
                                uri,
                                Intent.FLAG_GRANT_READ_URI_PERMISSION
                            )
                        } catch (e: SecurityException) {
                            Log.w(TAG, "Impossible de rendre la permission persistante, tentative de lecture classique : ${e.message}")
                        }

                        val fileName = getFileName(uri)
                        copyFile(result, uri, fileName)
                    } else {
                        sendUnsupportedUriMessage(result)
                    }
                } else {
                    sendUnsupportedUriMessage(result)
                }
            } else {
                sendUnsupportedUriMessage(result)
            }
        } catch (ex: Exception) {
            sendErrorMessage(result, ex.message)
        }
    }

    fun clearTemporaryFiles(result: MethodChannel.Result) {
        try {
            executorService.submit(ClearCacheCallable(context, result))
        } catch (ex: Exception) {
            sendErrorMessage(result, ex.message)
        }
    }

    private fun parseUri(uriString: String): Uri? {
        return try {
            Uri.parse(uriString)
        } catch (ex: Exception) {
            Log.e(TAG, "Failed to parse uri: $ex")
            null
        }
    }

    private fun getFileName(uri: Uri): String {
        var filename: String? = null

        try {
            val cursor: Cursor? = context.contentResolver.query(
                uri, 
                arrayOf(OpenableColumns.DISPLAY_NAME), 
                null, 
                null, 
                null
            )
            cursor?.use {
                if (it.moveToFirst()) {
                    val index = it.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                    if (index != -1) {
                        filename = it.getString(index)
                    }
                }
            }

            if (filename.isNullOrEmpty()) {
                filename = uri.lastPathSegment
            }
        } catch (ex: Exception) {
            Log.e(TAG, "Failed to get file name: $ex")
        }

        if (filename.isNullOrEmpty()) {
            filename = "${Random().nextInt(100000)}"
        }

        return filename!!
    }

    private fun copyFile(result: MethodChannel.Result, uri: Uri, name: String) {
        executorService.submit(CopyFileCallable(context, result, uri, name))
    }

    private fun sendUnsupportedUriMessage(result: MethodChannel.Result) {
        result.error("URI_NOT_SUPPORTED", "Uri not supported", null)
    }

    private fun sendErrorMessage(result: MethodChannel.Result, message: String?) {
        result.error("IO_EXCEPTION", message, null)
    }

    private class CopyFileCallable(
        private val context: Context,
        private val result: MethodChannel.Result,
        private val uri: Uri,
        private val name: String
    ) : Callable<Boolean> {

        override fun call(): Boolean {
            var inputStream: InputStream? = null
            var outputStream: FileOutputStream? = null
            try {
                val cacheDirectory = Companion.getCacheDirectory(context)
                val outputFile = File(cacheDirectory, name)

                // Utilisation directe du flux d'octets avec permission accordée
                inputStream = context.contentResolver.openInputStream(uri)
                    ?: throw IOException("Failed to open input stream from URI")
                outputStream = FileOutputStream(outputFile)

                val buffer = ByteArray(4096)
                var bytesRead: Int
                while (inputStream.read(buffer).also { bytesRead = it } != -1) {
                    outputStream.write(buffer, 0, bytesRead)
                }

                if (outputFile.exists() && outputFile.length() > 0) {
                    result.success(outputFile.absolutePath)
                } else {
                    throw IOException("Failed to verify copied file")
                }

            } catch (ex: Exception) {
                result.error("IO_EXCEPTION", ex.message, null)
            } finally {
                try { inputStream?.close() } catch (e: Exception) {}
                try { outputStream?.close() } catch (e: Exception) {}
            }
            return true
        }
    }

    private class ClearCacheCallable(
        private val context: Context,
        private val result: MethodChannel.Result
    ) : Callable<Boolean> {

        private fun delete(file: File) {
            val subfiles = file.listFiles()
            if (subfiles != null) {
                for (i in subfiles) {
                    if (i.isDirectory) {
                        delete(i)
                    }
                    i.delete()
                }
            }
        }

        override fun call(): Boolean {
            try {
                val cacheDirectory = context.cacheDir
                val appCacheDirectory = File(cacheDirectory, "uri_to_file")
                delete(appCacheDirectory)
                result.success(true)
            } catch (ex: Exception) {
                result.error("IO_EXCEPTION", ex.message, null)
            }
            return true
        }
    }

    companion object {
        private const val TAG = "UriToFile"
        private val executorService: ExecutorService = Executors.newFixedThreadPool(3)

        @Synchronized
        @Throws(IOException::class)
        fun getCacheDirectory(context: Context): File {
            val cacheDirectory = context.cacheDir
            var fileDirectory = UUID.randomUUID().toString()
            var outputDirectory = File(cacheDirectory, "uri_to_file" + File.separator + fileDirectory)

            while (outputDirectory.exists()) {
                fileDirectory = UUID.randomUUID().toString()
                outputDirectory = File(cacheDirectory, "uri_to_file" + File.separator + fileDirectory)
            }

            return if (outputDirectory.mkdirs()) {
                outputDirectory
            } else {
                throw IOException("Failed to create output directory")
            }
        }
    }
}