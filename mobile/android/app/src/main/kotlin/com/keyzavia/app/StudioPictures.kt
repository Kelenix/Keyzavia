package com.keyzavia.app

import android.app.Activity
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.media.ExifInterface
import android.net.Uri
import android.os.Build
import android.os.ext.SdkExtensions
import android.provider.MediaStore
import com.keyzavia.keyboard.view.KeyboardPreview
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors
import kotlin.math.max
import kotlin.math.roundToInt

/**
 * Pictures of the Studio (INTAKE §9): a photo chosen with the system picker, which needs no
 * permission, copied into the app's private folder and never sent anywhere; its crop for the
 * keyboard background; and the picture of a created theme. Slow work runs off the main thread.
 */
class StudioPictures(private val activity: Activity) {
    private val worker = Executors.newSingleThreadExecutor()
    private var pending: Pair<File, MethodChannel.Result>? = null

    /** `pickPhoto` {out}: the photo's size once copied to `out`; null if cancelled, empty if unreadable. */
    fun pick(call: MethodCall, result: MethodChannel.Result) {
        pending?.second?.success(null)
        pending = File(call.argument<String>("out")!!) to result
        val intent = if (hasPhotoPicker()) Intent(MediaStore.ACTION_PICK_IMAGES) else Intent(Intent.ACTION_GET_CONTENT).addCategory(Intent.CATEGORY_OPENABLE)
        activity.startActivityForResult(intent.setType("image/*"), PICK_PHOTO)
    }

    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode != PICK_PHOTO) return
        val (out, result) = pending ?: return
        pending = null
        val uri = data?.data.takeIf { resultCode == Activity.RESULT_OK } ?: return result.success(null)
        work(result) { copy(uri, out)?.let { mapOf("width" to it.width, "height" to it.height) } ?: emptyMap() }
    }

    /** `cropPhoto` {source, out, left, top, width, height, outWidth, outHeight}: true once written. */
    fun crop(call: MethodCall, result: MethodChannel.Result) = work(result) {
        val source = BitmapFactory.decodeFile(call.argument<String>("source")!!) ?: return@work false
        val part = Bitmap.createBitmap(source, call.int("left"), call.int("top"), call.int("width"), call.int("height"))
        Bitmap.createScaledBitmap(part, call.int("outWidth"), call.int("outHeight"), true).writeTo(File(call.argument<String>("out")!!), Bitmap.CompressFormat.JPEG)
    }

    /**
     * `renderTheme` {theme, background, font, language, out}: the theme's picture, drawn by the
     * keyboard itself, 540 pixels wide like the catalog thumbnails. False if the theme is invalid.
     */
    fun render(call: MethodCall, result: MethodChannel.Result) {
        val preview = KeyboardPreview(activity) {}
        val shown = KeyboardPreviewFactory.show(preview, call.arguments as Map<*, *>)
        preview.release()
        if (!shown) return result.success(false)
        // 400 dp wide: the proportions of the catalog pictures (shared/theme-schema/src/render-svg.ts).
        val drawn = preview.snapshot((400 * activity.resources.displayMetrics.density).roundToInt())
        work(result) {
            Bitmap.createScaledBitmap(drawn, THUMBNAIL_WIDTH, THUMBNAIL_WIDTH * drawn.height / drawn.width, true)
                .writeTo(File(call.argument<String>("out")!!), Bitmap.CompressFormat.PNG)
        }
    }

    /** Decoded small enough for the crop screen (long side ≤ [MAX_PHOTO]), turned upright. */
    private fun copy(uri: Uri, out: File): Bitmap? = runCatching {
        val resolver = activity.contentResolver
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        resolver.openInputStream(uri)!!.use { BitmapFactory.decodeStream(it, null, bounds) }
        var sample = 1
        while (max(bounds.outWidth, bounds.outHeight) / sample > MAX_PHOTO) sample *= 2
        val decoded = resolver.openInputStream(uri)!!.use { BitmapFactory.decodeStream(it, null, BitmapFactory.Options().apply { inSampleSize = sample }) }!!
        val degrees = resolver.openInputStream(uri)!!.use {
            when (ExifInterface(it).getAttributeInt(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL)) {
                ExifInterface.ORIENTATION_ROTATE_90 -> 90f
                ExifInterface.ORIENTATION_ROTATE_180 -> 180f
                ExifInterface.ORIENTATION_ROTATE_270 -> 270f
                else -> 0f
            }
        }
        val upright = if (degrees == 0f) decoded else Bitmap.createBitmap(decoded, 0, 0, decoded.width, decoded.height, Matrix().apply { setRotate(degrees) }, true)
        upright.takeIf { it.writeTo(out, Bitmap.CompressFormat.JPEG) }
    }.getOrNull()

    private fun Bitmap.writeTo(file: File, format: Bitmap.CompressFormat): Boolean {
        file.parentFile?.mkdirs()
        return file.outputStream().use { compress(format, JPEG_QUALITY, it) }
    }

    private fun <T> work(result: MethodChannel.Result, task: () -> T) = worker.execute {
        val value = runCatching(task).getOrNull()
        activity.runOnUiThread { result.success(value) }
    }

    private fun MethodCall.int(name: String) = argument<Number>(name)!!.toInt()

    /** Android's photo picker: Android 13, or 11 and 12 once updated by Google Play. */
    private fun hasPhotoPicker() = Build.VERSION.SDK_INT >= 33 ||
        (Build.VERSION.SDK_INT >= 30 && SdkExtensions.getExtensionVersion(Build.VERSION_CODES.R) >= 2)

    private companion object {
        const val PICK_PHOTO = 7001
        const val MAX_PHOTO = 2048
        const val JPEG_QUALITY = 90
        const val THUMBNAIL_WIDTH = 540
    }
}
