package com.kikegonram.rolita

import android.content.ActivityNotFoundException
import android.content.ContentUris
import android.content.ContentValues
import android.content.Intent
import android.net.Uri
import android.provider.MediaStore
import android.view.WindowManager
import com.yausername.ffmpeg.FFmpeg
import com.yausername.youtubedl_android.YoutubeDL
import com.yausername.youtubedl_android.YoutubeDLRequest
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

/** Puente con youtubedl-android: motor, "Compartir" y guardado de archivos. */
class MainActivity : FlutterActivity() {
    private val worker = Executors.newSingleThreadExecutor()
    private var channel: MethodChannel? = null
    private var pending: String? = null
    private val workDir by lazy { File(cacheDir, "descargas") }

    private fun sharedText(intent: Intent?) =
        if (intent?.action == Intent.ACTION_SEND) intent.getStringExtra(Intent.EXTRA_TEXT) else null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        pending = sharedText(intent)
        val created = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "rolita/engine")
        created.setMethodCallHandler(::handle)
        channel = created
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        sharedText(intent)?.let { channel?.invokeMethod("share", it) }
    }

    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "takeShare" -> {
                result.success(pending)
                pending = null
            }
            "workDir" -> result.success(workDir.absolutePath)
            "awake" -> {
                val flag = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
                if (call.arguments as Boolean) window.addFlags(flag) else window.clearFlags(flag)
                result.success(null)
            }
            "saved" -> background(result) { saved(call.arguments == "audio") }
            "open" -> {
                val type = if (call.argument<String>("kind") == "audio") "audio/*" else "video/*"
                val intent = Intent(Intent.ACTION_VIEW)
                    .setDataAndType(Uri.parse(call.argument<String>("uri")), type)
                    .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                try {
                    startActivity(intent)
                    result.success(null)
                } catch (e: ActivityNotFoundException) {
                    result.error("abrir", "No hay una app para abrirlo", null)
                }
            }
            "delete" -> background(result) {
                // Solo permite borrar lo que esta app guardó.
                val uri = Uri.parse(call.arguments as String)
                check(contentResolver.delete(uri, null, null) > 0) { "No se pudo borrar" }
                null
            }
            "init" -> background(result) {
                YoutubeDL.getInstance().init(applicationContext)
                FFmpeg.getInstance().init(applicationContext)
                null
            }
            "update" -> background(result) {
                YoutubeDL.getInstance()
                    .updateYoutubeDL(applicationContext, YoutubeDL.UpdateChannel.STABLE)
                null
            }
            "list" -> background(result) {
                execute(call.argument("url")!!, call.argument("args")!!)
            }
            "download" -> background(result) {
                download(
                    call.argument("url")!!,
                    call.argument("args")!!,
                    call.argument<String>("kind") == "audio",
                )
                null
            }
            else -> result.notImplemented()
        }
    }

    private fun background(result: MethodChannel.Result, work: () -> Any?) {
        worker.execute {
            try {
                val value = work()
                runOnUiThread { result.success(value) }
            } catch (e: Throwable) {
                runOnUiThread { result.error("motor", e.message ?: e.toString(), null) }
            }
        }
    }

    private fun send(line: String) = runOnUiThread { channel?.invokeMethod("line", line) }

    private fun execute(url: String, args: List<String>): String {
        val request = YoutubeDLRequest(url)
        // Sin caché el motor vuelve a resolver la protección de YouTube cada vez.
        request.addOption("--cache-dir", File(cacheDir, "yt-dlp").absolutePath)
        request.addCommands(args)
        return YoutubeDL.getInstance().execute(request, null) { _, _, line ->
            // Solo el avance y las etapas ("[youtube] …", "[ExtractAudio] …").
            if (line.startsWith("PROG|") ||
                (line.startsWith("[") && !line.startsWith("[download]"))
            ) {
                send(line)
            }
        }.out
    }

    private fun download(url: String, args: List<String>, audio: Boolean) {
        workDir.deleteRecursively()
        workDir.mkdirs()
        try {
            execute(url, args)
            val extension = if (audio) "mp3" else "mp4"
            val files = workDir.listFiles { file -> file.extension == extension }.orEmpty()
            check(files.isNotEmpty()) { "No se generó el archivo" }
            send("SAVE|")
            files.forEach { publish(it, audio) }
        } finally {
            workDir.deleteRecursively()
        }
    }

    private fun collection(audio: Boolean) =
        if (audio) MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
        else MediaStore.Video.Media.EXTERNAL_CONTENT_URI

    /** Lo que esta app guardó en su carpeta; no requiere permisos. */
    private fun saved(audio: Boolean): List<Map<String, Any>> {
        val folder = if (audio) "Music/Rolita/" else "Movies/Rolita/"
        val columns = arrayOf(
            MediaStore.MediaColumns._ID,
            MediaStore.MediaColumns.DISPLAY_NAME,
            MediaStore.MediaColumns.SIZE,
            MediaStore.MediaColumns.DATE_MODIFIED,
        )
        val found = mutableListOf<Map<String, Any>>()
        contentResolver.query(
            collection(audio),
            columns,
            "${MediaStore.MediaColumns.RELATIVE_PATH} = ?",
            arrayOf(folder),
            null,
        )?.use { cursor ->
            while (cursor.moveToNext()) {
                val uri = ContentUris.withAppendedId(collection(audio), cursor.getLong(0))
                found.add(
                    mapOf(
                        "name" to cursor.getString(1).orEmpty(),
                        "uri" to uri.toString(),
                        "bytes" to cursor.getLong(2),
                        // MediaStore guarda segundos.
                        "modified" to cursor.getLong(3) * 1000,
                    ),
                )
            }
        }
        return found
    }

    /** Copia el archivo a Music/Rolita o Movies/Rolita (Android 10 o superior). */
    private fun publish(file: File, audio: Boolean) {
        val collection = collection(audio)
        val values = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, file.name)
            put(MediaStore.MediaColumns.MIME_TYPE, if (audio) "audio/mpeg" else "video/mp4")
            put(
                MediaStore.MediaColumns.RELATIVE_PATH,
                if (audio) "Music/Rolita" else "Movies/Rolita",
            )
            put(MediaStore.MediaColumns.IS_PENDING, 1)
        }
        val uri = checkNotNull(contentResolver.insert(collection, values)) { "No se pudo guardar" }
        try {
            checkNotNull(contentResolver.openOutputStream(uri)).use { output ->
                file.inputStream().use { it.copyTo(output) }
            }
        } catch (e: Exception) {
            contentResolver.delete(uri, null, null)
            throw e
        }
        val done = ContentValues().apply { put(MediaStore.MediaColumns.IS_PENDING, 0) }
        contentResolver.update(uri, done, null, null)
    }
}
