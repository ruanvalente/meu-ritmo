package com.ruanvalente.meuRitmo

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.media.ExifInterface
import com.googlecode.tesseract.android.TessBaseAPI
import java.io.ByteArrayInputStream
import java.io.File
import java.io.IOException

private const val MAX_PHOTO_BYTES = 12 * 1024 * 1024
private const val MAX_PHOTO_PIXELS = 24_000_000L
private const val MAX_RECOGNITION_EDGE = 2600
private const val MAX_TEXT_LENGTH = 200_000
private const val MODEL_NAME = "por.traineddata"
private const val MODEL_BYTES = 1_982_756L
private val paragraphBreak = Regex("\\n[ \\t]*\\n+")
private val lineBreak = Regex("[ \\t]*\\n[ \\t]*")

internal class ImportFileError(val code: String) : IOException()

internal class PageOcr(private val context: Context) {
    fun recognize(photo: ByteArray): String {
        if (photo.size > MAX_PHOTO_BYTES) throw ImportFileError("file_too_large")
        val bitmap = decodePage(photo)
        val tess = TessBaseAPI()
        try {
            if (!tess.init(prepareModel().absolutePath, "por", TessBaseAPI.OEM_LSTM_ONLY)) {
                throw ImportFileError("photo_unreadable")
            }
            tess.pageSegMode = TessBaseAPI.PageSegMode.PSM_AUTO
            tess.setImage(bitmap)
            val raw = tess.getUTF8Text().orEmpty()
            if (raw.length > MAX_TEXT_LENGTH) throw ImportFileError("text_too_long")
            return raw.trim().split(paragraphBreak).joinToString("\n") {
                it.replace(lineBreak, " ").trim()
            }
        } finally {
            tess.recycle()
            bitmap.recycle()
        }
    }

    private fun decodePage(photo: ByteArray): Bitmap {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeByteArray(photo, 0, photo.size, bounds)
        if (bounds.outWidth <= 0 || bounds.outHeight <= 0) {
            throw ImportFileError("photo_unreadable")
        }
        if (bounds.outWidth.toLong() * bounds.outHeight > MAX_PHOTO_PIXELS) {
            throw ImportFileError("file_too_large")
        }

        var sample = 1
        val maxEdge = maxOf(bounds.outWidth, bounds.outHeight)
        while (maxEdge / sample > MAX_RECOGNITION_EDGE) sample *= 2
        val transform = orientation(photo)
        val options = BitmapFactory.Options().apply { inSampleSize = sample }
        val bitmap = BitmapFactory.decodeByteArray(photo, 0, photo.size, options)
            ?: throw ImportFileError("photo_unreadable")
        if (transform.isIdentity) return bitmap
        val upright = Bitmap.createBitmap(bitmap, 0, 0, bitmap.width, bitmap.height, transform, true)
        if (upright !== bitmap) bitmap.recycle()
        return upright
    }

    private fun orientation(photo: ByteArray): Matrix {
        val exif = ExifInterface(ByteArrayInputStream(photo))
        return Matrix().apply {
            when (exif.getAttributeInt(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL)) {
                ExifInterface.ORIENTATION_FLIP_HORIZONTAL -> setScale(-1f, 1f)
                ExifInterface.ORIENTATION_ROTATE_180 -> setRotate(180f)
                ExifInterface.ORIENTATION_FLIP_VERTICAL -> setScale(1f, -1f)
                ExifInterface.ORIENTATION_TRANSPOSE -> {
                    setRotate(90f)
                    postScale(-1f, 1f)
                }
                ExifInterface.ORIENTATION_ROTATE_90 -> setRotate(90f)
                ExifInterface.ORIENTATION_TRANSVERSE -> {
                    setRotate(-90f)
                    postScale(-1f, 1f)
                }
                ExifInterface.ORIENTATION_ROTATE_270 -> setRotate(-90f)
            }
        }
    }

    private fun prepareModel(): File {
        val root = File(context.noBackupFilesDir, "ocr-4.1.0")
        val data = File(root, "tessdata")
        val model = File(data, MODEL_NAME)
        if (model.length() == MODEL_BYTES) return root

        if (!data.isDirectory && !data.mkdirs()) throw IOException("OCR folder unavailable")
        val temporary = File.createTempFile("por-", ".tmp", data)
        try {
            context.assets.open("tessdata/$MODEL_NAME").use { input ->
                temporary.outputStream().use { output -> input.copyTo(output) }
            }
            if (temporary.length() != MODEL_BYTES || !temporary.renameTo(model)) {
                throw IOException("OCR model unavailable")
            }
            return root
        } finally {
            temporary.delete()
        }
    }
}
