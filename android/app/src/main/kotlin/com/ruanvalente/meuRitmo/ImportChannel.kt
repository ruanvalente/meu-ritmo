package com.ruanvalente.meuRitmo

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.provider.OpenableColumns
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.IOException
import java.util.concurrent.Executors

private const val PDF_PICK_REQUEST = 40721
private const val MAX_PDF_BYTES = 10 * 1024 * 1024
private const val PDF_MIME = "application/pdf"

internal class ImportChannel(private val activity: Activity, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "com.ruanvalente.meuRitmo/import")
    private val worker = Executors.newSingleThreadExecutor()
    private var pendingPdf: MethodChannel.Result? = null

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "pickPdf" -> pickPdf(result)
                "recognizePage" -> {
                    val data = call.arguments as? ByteArray
                    if (data == null) {
                        result.error("photo_unreadable", null, null)
                    } else {
                        process(result, "photo_unreadable") {
                            PageOcr(activity.applicationContext).recognize(data)
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun pickPdf(result: MethodChannel.Result) {
        if (pendingPdf != null) {
            result.error("pdf_unavailable", null, null)
            return
        }
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            type = PDF_MIME
            addCategory(Intent.CATEGORY_OPENABLE)
            putExtra(Intent.EXTRA_LOCAL_ONLY, true)
        }
        try {
            activity.startActivityForResult(intent, PDF_PICK_REQUEST)
            pendingPdf = result
        } catch (_: ActivityNotFoundException) {
            result.error("pdf_unavailable", null, null)
        }
    }

    fun onActivityResult(request: Int, resultCode: Int, data: Intent?): Boolean {
        if (request != PDF_PICK_REQUEST) return false
        val result = pendingPdf ?: return true
        pendingPdf = null
        val uri = data?.data
        if (resultCode == Activity.RESULT_OK && uri != null) {
            process(result, "pdf_unreadable") { readSelectedPdf(uri) }
        } else {
            result.success(null)
        }
        return true
    }

    private fun readSelectedPdf(uri: Uri): ByteArray = try {
        readPdf(uri)
    } catch (_: IllegalStateException) {
        throw ImportFileError("pdf_unreadable")
    } catch (_: UnsupportedOperationException) {
        throw ImportFileError("pdf_unreadable")
    }

    private fun readPdf(uri: Uri): ByteArray {
        val resolver = activity.contentResolver
        val mime = resolver.getType(uri)
        if (mime != null && mime != PDF_MIME && mime != "application/octet-stream") {
            throw ImportFileError("unsupported_pdf")
        }
        val declaredSize = resolver.query(uri, arrayOf(OpenableColumns.SIZE), null, null, null)
            ?.use { if (it.moveToFirst()) it.getLong(0) else null }
        if (declaredSize != null && declaredSize > MAX_PDF_BYTES) {
            throw ImportFileError("file_too_large")
        }
        val input = resolver.openInputStream(uri) ?: throw ImportFileError("pdf_unreadable")
        return input.use {
            val output = ByteArrayOutputStream()
            val chunk = ByteArray(DEFAULT_BUFFER_SIZE)
            while (true) {
                val count = it.read(chunk, 0, minOf(chunk.size, MAX_PDF_BYTES - output.size() + 1))
                if (count < 0) break
                if (count > MAX_PDF_BYTES - output.size()) throw ImportFileError("file_too_large")
                output.write(chunk, 0, count)
            }
            output.toByteArray()
        }
    }

    private fun process(result: MethodChannel.Result, fallback: String, operation: () -> Any) {
        worker.execute {
            try {
                val data = operation()
                activity.runOnUiThread { result.success(data) }
            } catch (error: ImportFileError) {
                activity.runOnUiThread { result.error(error.code, null, null) }
            } catch (_: IOException) {
                activity.runOnUiThread { result.error(fallback, null, null) }
            } catch (_: SecurityException) {
                activity.runOnUiThread { result.error(fallback, null, null) }
            } catch (_: IllegalArgumentException) {
                activity.runOnUiThread { result.error(fallback, null, null) }
            }
        }
    }

    fun close() {
        channel.setMethodCallHandler(null)
        pendingPdf?.success(null)
        pendingPdf = null
        worker.shutdown()
    }
}
