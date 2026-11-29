package com.ajayff4.fileexplorer

import android.app.KeyguardManager
import android.app.WallpaperManager
import android.content.ActivityNotFoundException
import android.content.BroadcastReceiver
import android.content.ContentUris
import android.content.Context
import android.content.IntentFilter
import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.content.pm.ShortcutInfo
import android.content.pm.ShortcutManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.graphics.drawable.Icon
import android.graphics.pdf.PdfRenderer
import android.content.ClipData
import android.content.ContentValues
import android.media.MediaScannerConnection
import android.media.audiofx.Visualizer
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.os.Parcelable
import android.os.ParcelFileDescriptor
import android.util.Log
import android.os.StatFs
import android.provider.MediaStore
import android.provider.Settings
import android.view.WindowManager
import androidx.core.content.FileProvider
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.io.IOException
import java.security.MessageDigest
import kotlin.math.pow

class MainActivity: FlutterFragmentActivity() {
    private val ALL_FILES_ACCESS_REQUEST_CODE = 4700
    private val APP_LOCK_CONFIRM_REQUEST_CODE = 4701
    private val appLockChannel = "com.ajayff4.fileexplorer/app_lock"
    private val storageChannel = "com.ajayff4.fileexplorer/storage"
    private val apkIconChannel = "com.ajayff4.fileexplorer/apk_icon"
    private val appManagerChannel = "com.ajayff4.fileexplorer/app_manager"
    private val thumbnailChannel = "com.ajayff4.fileexplorer/thumbnail"
    private val wallpaperChannel = "com.ajayff4.fileexplorer/wallpaper"
    private val mediaActionsChannel = "com.ajayff4.fileexplorer/media_actions"
    private val mediaStoreChannel = "com.ajayff4.fileexplorer/media_store"
    private val wakelockChannel = "com.ajayff4.fileexplorer/wakelock"
    private val audioVisualizerChannel = "com.ajayff4.fileexplorer/audio_visualizer"
    private val audioVisualizerFftChannel = "com.ajayff4.fileexplorer/audio_visualizer/fft"
    private val visualizerBands = 32
    private var audioVisualizer: Visualizer? = null
    private var visualizerSink: EventChannel.EventSink? = null
    private val visualizerHandler = Handler(Looper.getMainLooper())
    private val incomingChannel = "com.ajayff4.fileexplorer/incoming"
    private var incomingMethodChannel: MethodChannel? = null
    private var pendingIncomingPaths: List<String>? = null
    private var pendingPinnedShortcut: Map<String, Any?>? = null
    private val shortcutsChannel = "com.ajayff4.fileexplorer/shortcuts"
    private val pdfChannel = "com.ajayff4.fileexplorer/pdf"
    private val pdfExecutor = java.util.concurrent.Executors.newSingleThreadExecutor()
    private var pdfRenderer: PdfRenderer? = null
    private var pdfRendererPath: String? = null
    private val EXTRA_PINNED_PATH = "com.ajayff4.fileexplorer.extra.PINNED_PATH"
    private val EXTRA_PINNED_IS_FOLDER =
        "com.ajayff4.fileexplorer.extra.PINNED_IS_FOLDER"
    private var appManagerMethodChannel: MethodChannel? = null
    private var packageChangeReceiver: BroadcastReceiver? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Surface a file opened via "Open with" / a share-into before the
        // Flutter engine is ready; handled once the channel exists.
        handleIntent(intent)
        registerPackageChangeReceiver()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleIntent(intent)
    }

    /// Routes ACTION_VIEW / ACTION_SEND / ACTION_SEND_MULTIPLE intents to Flutter
    /// so the built-in viewers can open the file(s) instead of a 3rd-party app.
    /// Pinned home-screen shortcuts carry a path extra and are forwarded too.
    private fun handleIntent(intent: Intent?) {
        if (intent == null) return
        val pinnedPath = intent.getStringExtra(EXTRA_PINNED_PATH)
        if (pinnedPath != null) {
            forwardPinnedShortcut(
                pinnedPath,
                intent.getBooleanExtra(EXTRA_PINNED_IS_FOLDER, false),
            )
            return
        }
        val uris = when (intent.action) {
            Intent.ACTION_VIEW -> intent.data?.let { listOf(it) } ?: emptyList()
            Intent.ACTION_SEND -> {
                val extra = intent.getParcelableExtra<Parcelable>(Intent.EXTRA_STREAM)
                (extra as? Uri)?.let { listOf(it) } ?: emptyList()
            }
            Intent.ACTION_SEND_MULTIPLE -> collectClipUris(intent)
            else -> emptyList()
        }
        val paths = uris.mapNotNull { resolvePath(it) }
        if (paths.isNotEmpty()) forwardIncomingFiles(paths)
    }

    private fun collectClipUris(intent: Intent): List<Uri> {
        val uris = mutableListOf<Uri>()
        intent.clipData?.let { clip ->
            for (i in 0 until clip.itemCount) uris.add(clip.getItemAt(i).uri)
        }
        if (uris.isEmpty()) {
            intent.getParcelableArrayListExtra<Parcelable>(Intent.EXTRA_STREAM)
                ?.forEach { (it as? Uri)?.let { u -> uris.add(u) } }
        }
        return uris
    }

    /// Resolves an incoming URI to a filesystem path. Content URIs are resolved
    /// via MediaStore when possible, otherwise copied into the app cache.
    private fun resolvePath(uri: Uri): String? {
        return try {
            when (uri.scheme) {
                "file" -> uri.path
                "content" -> resolveContentPath(uri)
                else -> null
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun resolveContentPath(uri: Uri): String? {
        // 1) MediaStore-backed URIs (image/video/audio/Downloads collections).
        try {
            val proj = arrayOf(MediaStore.MediaColumns.DATA)
            contentResolver.query(uri, proj, null, null, null)?.use { c ->
                if (c.moveToFirst()) {
                    val idx = c.getColumnIndex(MediaStore.MediaColumns.DATA)
                    if (idx >= 0) {
                        val p = c.getString(idx)
                        if (!p.isNullOrEmpty()) return p
                    }
                }
            }
        } catch (_: Exception) {
        }
        // 2) File-manager providers (e.g. ES File Explorer) often embed the real
        //    filesystem path in the URI, e.g.
        //    content://com.estrongs.files/storage/emulated/0/Download/x.jpg
        //    -> /storage/emulated/0/Download/x.jpg
        val rawPath = uri.path
        if (!rawPath.isNullOrEmpty() && rawPath.startsWith("/")) {
            val f = File(rawPath)
            if (f.canRead()) return rawPath
        }
        // 3) Fallback: copy the stream into our cache (needs the sending app to
        //    have granted read access to the URI).
        return try {
            val name = (uri.lastPathSegment?.substringAfterLast('/')
                ?.takeIf { it.isNotEmpty() } ?: "shared_${System.currentTimeMillis()}")
            val cacheFile = File(cacheDir, "incoming_$name")
            contentResolver.openInputStream(uri)?.use { input ->
                cacheFile.outputStream().use { out -> input.copyTo(out) }
            }
            if (cacheFile.length() > 0) cacheFile.absolutePath else null
        } catch (_: Exception) {
            null
        }
    }

    private fun forwardIncomingFiles(paths: List<String>) {
        if (incomingMethodChannel != null) {
            incomingMethodChannel?.invokeMethod("onFiles", paths)
        } else {
            pendingIncomingPaths = paths
        }
    }

    private fun forwardPinnedShortcut(path: String, isFolder: Boolean) {
        val payload = mapOf("path" to path, "isFolder" to isFolder)
        if (incomingMethodChannel != null) {
            incomingMethodChannel?.invokeMethod("onShortcut", payload)
        } else {
            pendingPinnedShortcut = payload
        }
    }

    private fun isPinShortcutSupported(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
        return getSystemService(ShortcutManager::class.java)
            ?.isRequestPinShortcutSupported == true
    }

    /// Asks the launcher to pin a shortcut for [path]. Returns one of
    /// `pinned`, `already_pinned`, `unsupported`, or `failed`.
    private fun requestPinnedShortcut(
        path: String,
        label: String,
        isFolder: Boolean,
    ): String {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return "unsupported"
        val manager = getSystemService(ShortcutManager::class.java)
            ?: return "unsupported"
        if (!manager.isRequestPinShortcutSupported) return "unsupported"

        val id = "pinned-" + Integer.toHexString(path.hashCode())
        if (manager.pinnedShortcuts.any { it.id == id }) return "already_pinned"

        val launchIntent = Intent(this, MainActivity::class.java).apply {
            action = Intent.ACTION_VIEW
            putExtra(EXTRA_PINNED_PATH, path)
            putExtra(EXTRA_PINNED_IS_FOLDER, isFolder)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        }
        val safeLabel = label.trim().ifEmpty { File(path).name.ifEmpty { "Shortcut" } }
        val shortcut = ShortcutInfo.Builder(this, id)
            .setShortLabel(safeLabel)
            .setLongLabel(safeLabel)
            .setIcon(Icon.createWithResource(this, R.mipmap.ic_launcher))
            .setIntent(launchIntent)
            .build()

        return if (manager.requestPinShortcut(shortcut, null)) "pinned" else "failed"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Incoming "Open with" / share intents are forwarded to Dart through
        // this channel. A cold-start intent is queued in `pendingIncomingPaths`;
        // instead of pushing it here (the Dart handler may not be registered
        // yet), we expose it via `getPending` so Dart can pull it once ready.
        incomingMethodChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            incomingChannel,
        )
        incomingMethodChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "getPending" -> {
                    result.success(pendingIncomingPaths)
                    pendingIncomingPaths = null
                }
                "getPendingShortcut" -> {
                    result.success(pendingPinnedShortcut)
                    pendingPinnedShortcut = null
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, appLockChannel)
            .setMethodCallHandler { call, result ->
                if (call.method == "confirmDeviceCredential") {
                    confirmDeviceCredential(result)
                } else {
                    result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, shortcutsChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isSupported" -> result.success(isPinShortcutSupported())
                    "requestPin" -> {
                        val path = call.argument<String>("path")
                        if (path == null) {
                            result.error("missing_path", "Path is required", null)
                        } else {
                            result.success(
                                requestPinnedShortcut(
                                    path,
                                    call.argument<String>("label") ?: "",
                                    call.argument<Boolean>("isFolder") ?: false,
                                ),
                            )
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, pdfChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getPageCount" -> {
                        val path = call.argument<String>("path")
                        if (path == null) {
                            result.error("missing_path", "Path is required", null)
                        } else {
                            pdfExecutor.execute {
                                try {
                                    val count = pdfRendererFor(path).pageCount
                                    runOnUiThread { result.success(count) }
                                } catch (error: Exception) {
                                    runOnUiThread {
                                        result.error(
                                            "pdf_error",
                                            error.message ?: "Could not open PDF",
                                            null,
                                        )
                                    }
                                }
                            }
                        }
                    }
                    "renderPage" -> {
                        val path = call.argument<String>("path")
                        val pageIndex = call.argument<Int>("page")
                        val width = call.argument<Int>("width")
                        if (path == null || pageIndex == null || width == null) {
                            result.error(
                                "invalid_arguments",
                                "path, page and width are required",
                                null,
                            )
                        } else {
                            pdfExecutor.execute {
                                try {
                                    val bytes = renderPdfPage(path, pageIndex, width)
                                    runOnUiThread { result.success(bytes) }
                                } catch (error: Exception) {
                                    runOnUiThread {
                                        result.error(
                                            "pdf_error",
                                            error.message ?: "Could not render PDF page",
                                            null,
                                        )
                                    }
                                }
                            }
                        }
                    }
                    "close" -> {
                        pdfExecutor.execute {
                            closePdfRenderer()
                            runOnUiThread { result.success(null) }
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        setupVideoMergerBridge(this, flutterEngine)

        // The bundled yt-dlp media engine (Chaquopy/Python) and direct HTTP
        // downloader are both available in this single app build.
        maybeSetupDownloaderBridge(this, flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, storageChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getStorageVolumes" -> result.success(getStorageVolumes())
                    "getStorageStats" -> {
                        val path = call.argument<String>("path")
                        if (path == null) {
                            result.error("missing_path", "Path is required", null)
                        } else {
                            result.success(getStorageStats(path))
                        }
                    }
                    "isAllFilesAccessGranted" -> {
                        result.success(isAllFilesAccessGranted())
                    }
                    "requestAllFilesAccess" -> {
                        requestAllFilesAccess(result)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, apkIconChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getApkIcon" -> {
                        val path = call.argument<String>("path")
                        if (path == null) {
                            result.error("missing_path", "Path is required", null)
                        } else {
                            result.success(getApkIcon(path))
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        appManagerMethodChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            appManagerChannel,
        )
        appManagerMethodChannel?.setMethodCallHandler { call, result ->
                when (call.method) {
                    "listApps" -> result.success(listInstalledApps())
                    "getAppIcon" -> {
                        val packageName = call.argument<String>("packageName")
                        if (packageName == null) {
                            result.error("missing_package", "Package name is required", null)
                        } else {
                            result.success(getInstalledAppIcon(packageName))
                        }
                    }
                    "launchApp" -> {
                        val packageName = call.argument<String>("packageName")
                        result.success(packageName != null && launchApp(packageName))
                    }
                    "uninstallApp" -> {
                        val packageName = call.argument<String>("packageName")
                        if (packageName == null) {
                            result.error("missing_package", "Package name is required", null)
                        } else {
                            uninstallApp(packageName)
                            result.success(true)
                        }
                    }
                    "backupApp" -> {
                        val packageName = call.argument<String>("packageName")
                        if (packageName == null) {
                            result.error("missing_package", "Package name is required", null)
                        } else {
                            try {
                                result.success(backupApp(packageName))
                            } catch (error: Exception) {
                                result.error("backup_failed", error.message, null)
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, wallpaperChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "setWallpaper" -> {
                        val path = call.argument<String>("path")
                        if (path == null) {
                            result.error("missing_path", "Path is required", null)
                        } else if (setWallpaper(path)) {
                            result.success(null)
                        } else {
                            result.error(
                                "wallpaper_failed",
                                "Could not set wallpaper",
                                null,
                            )
                        }
                    }
                    "saveWallpaper" -> {
                        try {
                            val res = saveCurrentWallpapers()
                            Log.i(
                                "SaveWallpaper",
                                "result home=${res["home"]} lock=${res["lock"]} dir=${res["directory"]}",
                            )
                            result.success(res)
                        } catch (error: Exception) {
                            Log.e("SaveWallpaper", "saveCurrentWallpapers threw", error)
                            result.success(
                                mapOf(
                                    "directory" to null,
                                    "home" to null,
                                    "lock" to null,
                                ),
                            )
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, mediaActionsChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "shareFile" -> {
                        val path = call.argument<String>("path")
                        val mimeType = call.argument<String>("mimeType") ?: "*/*"
                        if (path == null) {
                            result.error("missing_path", "Path is required", null)
                        } else if (shareFile(path, mimeType)) {
                            result.success(null)
                        } else {
                            result.error("share_failed", "Could not share file", null)
                        }
                    }
                    "openFile" -> {
                        val path = call.argument<String>("path")
                        val mimeType = call.argument<String>("mimeType") ?: "*/*"
                        if (path == null) {
                            result.error("missing_path", "Path is required", null)
                        } else {
                            val outcome = openFileWithSystem(path, mimeType)
                            if (outcome.first) {
                                result.success(null)
                            } else {
                                result.error(
                                    "open_failed",
                                    outcome.second,
                                    null,
                                )
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, mediaStoreChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "queryMedia" -> {
                        val type = call.argument<String>("type")
                        if (type == null) {
                            result.error("missing_type", "Media type is required", null)
                        } else {
                            Thread {
                                try {
                                    val items = queryMedia(type)
                                    Handler(Looper.getMainLooper()).post {
                                        result.success(items)
                                    }
                                } catch (error: Exception) {
                                    Handler(Looper.getMainLooper()).post {
                                        result.error(
                                            "query_failed",
                                            error.message ?: "MediaStore query failed",
                                            null,
                                        )
                                    }
                                }
                            }.start()
                        }
                    }
                    "queryFiles" -> {
                        val path = call.argument<String>("path")
                        if (path == null) {
                            result.error("missing_path", "Path is required", null)
                        } else {
                            Thread {
                                try {
                                    val items = queryFiles(path)
                                    Handler(Looper.getMainLooper()).post {
                                        result.success(items)
                                    }
                                } catch (error: Exception) {
                                    Handler(Looper.getMainLooper()).post {
                                        result.error(
                                            "query_failed",
                                            error.message ?: "MediaStore query failed",
                                            null,
                                        )
                                    }
                                }
                            }.start()
                        }
                    }
                    "queryNewFiles" -> {
                        val limit = call.argument<Int>("limit") ?: 200
                        Thread {
                            try {
                                val items = queryNewFiles(limit)
                                Handler(Looper.getMainLooper()).post {
                                    result.success(items)
                                }
                            } catch (error: Exception) {
                                Handler(Looper.getMainLooper()).post {
                                    result.error(
                                        "query_failed",
                                        error.message ?: "New files query failed",
                                        null,
                                    )
                                }
                            }
                        }.start()
                    }
                    "countMedia" -> {
                        val type = call.argument<String>("type")
                        val path = call.argument<String>("path")
                        if (type == null || path == null) {
                            result.error(
                                "missing_argument",
                                "Media type and path are required",
                                null,
                            )
                        } else {
                            Thread {
                                try {
                                    val count = countMedia(type, path)
                                    Handler(Looper.getMainLooper()).post {
                                        result.success(count)
                                    }
                                } catch (error: Exception) {
                                    Handler(Looper.getMainLooper()).post {
                                        result.error(
                                            "count_failed",
                                            error.message ?: "MediaStore count failed",
                                            null,
                                        )
                                    }
                                }
                            }.start()
                        }
                    }
                    "scanFiles" -> {
                        val paths = call.argument<List<String>>("paths")
                        if (paths.isNullOrEmpty()) {
                            result.success(0)
                        } else {
                            // MediaScannerConnection.scanFile returns immediately;
                            // await completion (directory paths recurse) so the
                            // caller can re-query a repaired index right away.
                            Thread {
                                try {
                                    val latch =
                                        java.util.concurrent.CountDownLatch(paths.size)
                                    var scanned = 0
                                    MediaScannerConnection.scanFile(
                                        this,
                                        paths.toTypedArray(),
                                        null,
                                    ) { _, _ ->
                                        synchronized(latch) { scanned++ }
                                        latch.countDown()
                                    }
                                    latch.await(180, java.util.concurrent.TimeUnit.SECONDS)
                                    val done = synchronized(latch) { scanned }
                                    Handler(Looper.getMainLooper()).post {
                                        result.success(done)
                                    }
                                } catch (error: Exception) {
                                    Handler(Looper.getMainLooper()).post {
                                        result.error(
                                            "scan_failed",
                                            error.message ?: "Media scan failed",
                                            null,
                                        )
                                    }
                                }
                            }.start()
                        }
                    }
                    "saveQrToDownloads" -> {
                        val bytes = call.argument<ByteArray>("bytes")
                        val fileName =
                            call.argument<String>("fileName")
                                ?: "qr_${System.currentTimeMillis()}.png"
                        if (bytes == null) {
                            result.error("missing_bytes", "Image bytes are required", null)
                        } else {
                            Thread {
                                try {
                                    val savedPath = saveImageToDownloads(bytes, fileName)
                                    Handler(Looper.getMainLooper()).post {
                                        result.success(savedPath)
                                    }
                                } catch (error: Exception) {
                                    Handler(Looper.getMainLooper()).post {
                                        result.error(
                                            "save_failed",
                                            error.message ?: "Could not save QR image",
                                            null,
                                        )
                                    }
                                }
                            }.start()
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, thumbnailChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getThumbnail" -> {
                        val path = call.argument<String>("path")
                        val maxWidth = call.argument<Int>("maxWidth") ?: 256
                        if (path == null) {
                            result.error("missing_path", "Path is required", null)
                        } else {
                            Thread {
                                try {
                                    val bytes = getThumbnail(path, maxWidth)
                                    Handler(Looper.getMainLooper()).post {
                                        result.success(bytes)
                                    }
                                } catch (error: Exception) {
                                    Handler(Looper.getMainLooper()).post {
                                        result.error(
                                            "thumbnail_failed",
                                            error.message ?: "Thumbnail failed",
                                            null,
                                        )
                                    }
                                }
                            }.start()
                        }
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, wakelockChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "enable" -> {
                        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        result.success(null)
                    }
                    "disable" -> {
                        window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }

        // Live audio spectrum for the built-in audio player. Hooks the output
        // mix (session 0), so no player session id or permission is needed;
        // frames are log-spaced FFT magnitudes normalized to 0..1.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, audioVisualizerChannel)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "start" -> result.success(startAudioVisualizer())
                    "stop" -> {
                        stopAudioVisualizer()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, audioVisualizerFftChannel)
            .setStreamHandler(
                object : EventChannel.StreamHandler {
                    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                        visualizerSink = events
                    }

                    override fun onCancel(arguments: Any?) {
                        visualizerSink = null
                    }
                },
            )
    }

    override fun onDestroy() {
        packageChangeReceiver?.let { unregisterReceiver(it) }
        packageChangeReceiver = null
        stopAudioVisualizer()
        closePdfRenderer()
        pdfExecutor.shutdown()
        super.onDestroy()
    }

    private fun registerPackageChangeReceiver() {
        if (packageChangeReceiver != null) return
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                when (intent?.action) {
                    Intent.ACTION_PACKAGE_ADDED,
                    Intent.ACTION_PACKAGE_REMOVED,
                    Intent.ACTION_PACKAGE_REPLACED,
                    -> appManagerMethodChannel?.invokeMethod("onPackageChanged", null)
                }
            }
        }
        packageChangeReceiver = receiver
        val filter = IntentFilter().apply {
            addAction(Intent.ACTION_PACKAGE_ADDED)
            addAction(Intent.ACTION_PACKAGE_REMOVED)
            addAction(Intent.ACTION_PACKAGE_REPLACED)
            addDataScheme("package")
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            @Suppress("DEPRECATION")
            registerReceiver(receiver, filter)
        }
    }

    private fun pdfRendererFor(path: String): PdfRenderer {
        val cached = pdfRenderer
        if (cached != null && pdfRendererPath == path) {
            return cached
        }
        closePdfRenderer()
        val descriptor = ParcelFileDescriptor.open(
            File(path),
            ParcelFileDescriptor.MODE_READ_ONLY,
        )
        val renderer = PdfRenderer(descriptor)
        pdfRenderer = renderer
        pdfRendererPath = path
        return renderer
    }

    private fun closePdfRenderer() {
        try {
            pdfRenderer?.close()
        } catch (_: Exception) {
        }
        pdfRenderer = null
        pdfRendererPath = null
    }

    private fun renderPdfPage(path: String, pageIndex: Int, width: Int): ByteArray {
        val renderer = pdfRendererFor(path)
        if (pageIndex !in 0 until renderer.pageCount) {
            throw IllegalArgumentException("Page $pageIndex is out of range")
        }
        val page = renderer.openPage(pageIndex)
        val targetWidth = width.coerceAtLeast(1)
        val targetHeight = (targetWidth.toDouble() * page.height / page.width)
            .toInt()
            .coerceAtLeast(1)
        val bitmap = Bitmap.createBitmap(
            targetWidth,
            targetHeight,
            Bitmap.Config.ARGB_8888,
        )
        try {
            bitmap.eraseColor(android.graphics.Color.WHITE)
            page.render(bitmap, null, null, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
            val output = ByteArrayOutputStream()
            bitmap.compress(Bitmap.CompressFormat.PNG, 100, output)
            return output.toByteArray()
        } finally {
            page.close()
            bitmap.recycle()
        }
    }

    private fun startAudioVisualizer(): Boolean {
        if (audioVisualizer != null) return true
        return try {
            val visualizer = Visualizer(0)
            val captureSize = Visualizer.getCaptureSizeRange()[1]
            visualizer.captureSize = captureSize
            val rate = minOf(Visualizer.getMaxCaptureRate(), 20000)
            visualizer.setDataCaptureListener(
                object : Visualizer.OnDataCaptureListener {
                    override fun onWaveFormDataCapture(
                        visualizer: Visualizer?,
                        waveform: ByteArray?,
                        samplingRate: Int,
                    ) = Unit

                    override fun onFftDataCapture(
                        visualizer: Visualizer?,
                        fft: ByteArray?,
                        samplingRate: Int,
                    ) {
                        val bands = fftToBands(fft) ?: return
                        visualizerHandler.post { visualizerSink?.success(bands) }
                    }
                },
                rate,
                false,
                true,
            )
            visualizer.enabled = true
            audioVisualizer = visualizer
            true
        } catch (_: Exception) {
            stopAudioVisualizer()
            false
        }
    }

    private fun stopAudioVisualizer() {
        visualizerSink = null
        try {
            audioVisualizer?.enabled = false
            audioVisualizer?.release()
        } catch (_: Exception) {
        }
        audioVisualizer = null
    }

    /// Folds raw FFT bytes into [visualizerBands] log-spaced magnitudes in 0..1.
    private fun fftToBands(fft: ByteArray?): ArrayList<Double>? {
        if (fft == null || fft.size < 4) return null
        val bins = fft.size / 2
        val magnitudes = DoubleArray(bins) { k ->
            if (k == 0) {
                0.0
            } else {
                val re = fft[2 * k].toDouble()
                val im = fft[2 * k + 1].toDouble()
                kotlin.math.sqrt(re * re + im * im)
            }
        }
        val lo = 1.0
        val hi = (bins - 1).toDouble()
        val logLo = kotlin.math.ln(lo)
        val logHi = kotlin.math.ln(hi)
        return ArrayList<Double>(visualizerBands).apply {
            for (b in 0 until visualizerBands) {
                val start = kotlin.math.exp(logLo + (logHi - logLo) * b / visualizerBands)
                val end = kotlin.math.exp(logLo + (logHi - logLo) * (b + 1) / visualizerBands)
                var peak = 0.0
                for (k in start.toInt()..end.toInt().coerceAtLeast(start.toInt())) {
                    if (k in 1 until bins && magnitudes[k] > peak) peak = magnitudes[k]
                }
                val normalized = (peak / 180.0).coerceIn(0.0, 1.0)
                add(normalized.pow(0.75))
            }
        }
    }

    private fun getStorageVolumes(): List<Map<String, Any?>> {
        val volumes = linkedMapOf<String, MutableMap<String, Any?>>()
        val primaryRoot = Environment.getExternalStorageDirectory()

        volumes[primaryRoot.absolutePath] = volumeMap(
            id = "primary",
            label = "Internal storage",
            root = primaryRoot,
            isPrimary = true,
            isRemovable = false,
        )

        externalMediaDirs
            .mapNotNull { it?.let(::extractStorageRoot) }
            .filter { it.exists() }
            .forEachIndexed { index, root ->
                volumes.putIfAbsent(
                    root.absolutePath,
                    volumeMap(
                        id = "external-$index",
                        label = if (root.absolutePath == primaryRoot.absolutePath) {
                            "Internal storage"
                        } else {
                            "Removable storage"
                        },
                        root = root,
                        isPrimary = root.absolutePath == primaryRoot.absolutePath,
                        isRemovable = root.absolutePath != primaryRoot.absolutePath,
                    ),
                )
            }

        return volumes.values.toList()
    }

    private fun volumeMap(
        id: String,
        label: String,
        root: File,
        isPrimary: Boolean,
        isRemovable: Boolean,
    ): MutableMap<String, Any?> {
        val stats = getStorageStats(root.absolutePath)

        return mutableMapOf(
            "id" to id,
            "label" to label,
            "path" to root.absolutePath,
            "isPrimary" to isPrimary,
            "isRemovable" to isRemovable,
            "totalBytes" to stats["totalBytes"],
            "freeBytes" to stats["freeBytes"],
            "usedBytes" to stats["usedBytes"],
        )
    }

    private fun getStorageStats(path: String): Map<String, Long> {
        return try {
            val stat = StatFs(path)
            val totalBytes = stat.blockCountLong * stat.blockSizeLong
            val freeBytes = stat.availableBlocksLong * stat.blockSizeLong
            mapOf(
                "totalBytes" to totalBytes.coerceAtLeast(1L),
                "freeBytes" to freeBytes.coerceAtLeast(0L),
                "usedBytes" to (totalBytes - freeBytes).coerceAtLeast(0L),
            )
        } catch (error: IllegalArgumentException) {
            mapOf(
                "totalBytes" to 1L,
                "freeBytes" to 0L,
                "usedBytes" to 0L,
            )
        }
    }

    private fun extractStorageRoot(directory: File): File? {
        val marker = "/Android/"
        val path = directory.absolutePath
        val markerIndex = path.indexOf(marker)

        return if (markerIndex > 0) {
            File(path.substring(0, markerIndex))
        } else {
            directory
        }
    }

    private fun isAllFilesAccessGranted(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            Environment.isExternalStorageManager()
        } else {
            true
        }
    }

    private var pendingAllFilesAccessResult: MethodChannel.Result? = null
    private var pendingAppLockResult: MethodChannel.Result? = null

    private fun confirmDeviceCredential(result: MethodChannel.Result) {
        if (pendingAppLockResult != null) {
            result.error("busy", "Device credential confirmation already in progress", null)
            return
        }
        val keyguard = getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
        if (!keyguard.isKeyguardSecure) {
            result.error("not_configured", "Configure a device PIN, password, pattern, face, or fingerprint first", null)
            return
        }
        val intent = keyguard.createConfirmDeviceCredentialIntent(
            "Unlock File Explorer",
            "Verify with your device credential.",
        )
        if (intent == null) {
            result.error("unavailable", "Device credential confirmation is unavailable", null)
            return
        }
        pendingAppLockResult = result
        try {
            startActivityForResult(intent, APP_LOCK_CONFIRM_REQUEST_CODE)
        } catch (error: Exception) {
            pendingAppLockResult = null
            result.error("launch_failed", "Could not open device credential confirmation", null)
        }
    }

    private fun requestAllFilesAccess(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            result.success(true)
            return
        }
        if (isAllFilesAccessGranted()) {
            result.success(true)
            return
        }
        if (pendingAllFilesAccessResult != null) {
            result.error("busy", "All files access request already in progress", null)
            return
        }
        pendingAllFilesAccessResult = result
        val intent = Intent(
            Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION,
            Uri.parse("package:$packageName"),
        )
        try {
            startActivityForResult(intent, ALL_FILES_ACCESS_REQUEST_CODE)
        } catch (error: Exception) {
            pendingAllFilesAccessResult = null
            result.error("launch_failed", "Could not open All files access settings", null)
        }
    }

    override fun onActivityResult(
        requestCode: Int,
        resultCode: Int,
        data: Intent?,
    ) {
        if (requestCode == APP_LOCK_CONFIRM_REQUEST_CODE) {
            val pending = pendingAppLockResult
            pendingAppLockResult = null
            pending?.success(resultCode == RESULT_OK)
            return
        }
        if (requestCode == ALL_FILES_ACCESS_REQUEST_CODE) {
            val pending = pendingAllFilesAccessResult
            pendingAllFilesAccessResult = null
            pending?.success(isAllFilesAccessGranted())
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    @Suppress("DEPRECATION")
    private fun queryMedia(type: String): List<Map<String, Any?>> {
        val uri = mediaStoreUriFor(type) ?: return emptyList()
        return queryMediaRows(uri, null, null, extensionFilterFor(type))
    }

    @Suppress("DEPRECATION")
    private fun queryFiles(path: String): List<Map<String, Any?>> {
        val uri = MediaStore.Files.getContentUri(MediaStore.VOLUME_EXTERNAL)
        val dataColumn = MediaStore.MediaColumns.DATA
        val selection = "($dataColumn = ? OR $dataColumn LIKE ?) AND $dataColumn NOT LIKE ?"
        val selectionArgs = arrayOf(path, "$path/%", "%/.%")
        return queryMediaRows(uri, selection, selectionArgs)
    }

    @Suppress("DEPRECATION")
    private fun queryNewFiles(limit: Int): List<Map<String, Any?>> {
        val uri = MediaStore.Files.getContentUri(MediaStore.VOLUME_EXTERNAL)
        val pathColumn = MediaStore.MediaColumns.DATA
        val nameColumn = MediaStore.MediaColumns.DISPLAY_NAME
        val sizeColumn = MediaStore.MediaColumns.SIZE
        val addedColumn = MediaStore.MediaColumns.DATE_ADDED
        val projection = arrayOf(pathColumn, nameColumn, sizeColumn, addedColumn)
        val selection = "$pathColumn IS NOT NULL AND $addedColumn > 0"
        val items = mutableListOf<Map<String, Any?>>()
        val maxItems = limit.coerceIn(1, 500)

        contentResolver.query(
            uri,
            projection,
            selection,
            null,
            "$addedColumn DESC",
        )?.use { cursor ->
            val pathIndex = cursor.getColumnIndex(pathColumn)
            val nameIndex = cursor.getColumnIndex(nameColumn)
            val sizeIndex = cursor.getColumnIndex(sizeColumn)
            val addedIndex = cursor.getColumnIndex(addedColumn)

            while (cursor.moveToNext() && items.size < maxItems) {
                val path = if (pathIndex >= 0) cursor.getString(pathIndex) else null
                if (path.isNullOrEmpty() || hasHiddenSegment(path) || !File(path).isFile) {
                    continue
                }

                val addedAtMs = if (addedIndex >= 0) {
                    cursor.getLong(addedIndex) * 1000
                } else {
                    0L
                }
                if (addedAtMs <= 0L) continue

                items.add(
                    mapOf(
                        "path" to path,
                        "name" to if (nameIndex >= 0) {
                            cursor.getString(nameIndex) ?: File(path).name
                        } else {
                            File(path).name
                        },
                        "sizeBytes" to if (sizeIndex >= 0) cursor.getLong(sizeIndex) else 0L,
                        "addedAtMs" to addedAtMs,
                    ),
                )
            }
        }
        return items
    }

    @Suppress("DEPRECATION")
    private fun queryMediaRows(
        uri: Uri,
        selection: String?,
        selectionArgs: Array<String>?,
        extensionFilter: Set<String>? = null,
    ): List<Map<String, Any?>> {
        val projection = arrayOf(
            MediaStore.MediaColumns.DATA,
            MediaStore.MediaColumns.DISPLAY_NAME,
            MediaStore.MediaColumns.SIZE,
            MediaStore.MediaColumns.DATE_MODIFIED,
        )

        val items = mutableListOf<Map<String, Any?>>()
        contentResolver.query(uri, projection, selection, selectionArgs, null)?.use { cursor ->
            val pathColumn = cursor.getColumnIndex(MediaStore.MediaColumns.DATA)
            val nameColumn = cursor.getColumnIndex(MediaStore.MediaColumns.DISPLAY_NAME)
            val sizeColumn = cursor.getColumnIndex(MediaStore.MediaColumns.SIZE)
            val modifiedColumn = cursor.getColumnIndex(MediaStore.MediaColumns.DATE_MODIFIED)

            while (cursor.moveToNext()) {
                val path = if (pathColumn >= 0) cursor.getString(pathColumn) else null
                if (path.isNullOrEmpty() || hasHiddenSegment(path)) {
                    continue
                }

                val name = if (nameColumn >= 0) {
                    cursor.getString(nameColumn) ?: File(path).name
                } else {
                    File(path).name
                }
                if (extensionFilter != null && extensionOf(name) !in extensionFilter) {
                    continue
                }

                items.add(
                    mapOf(
                        "path" to path,
                        "name" to name,
                        "sizeBytes" to if (sizeColumn >= 0) cursor.getLong(sizeColumn) else 0L,
                        // DATE_MODIFIED is in seconds; expose milliseconds.
                        "modifiedAtMs" to if (modifiedColumn >= 0) {
                            cursor.getLong(modifiedColumn) * 1000
                        } else {
                            0L
                        },
                    )
                )
            }
        }
        return items
    }

    private fun extensionOf(name: String): String {
        val dotIndex = name.lastIndexOf('.')
        if (dotIndex <= 0 || dotIndex == name.length - 1) {
            return ""
        }
        return name.substring(dotIndex + 1).lowercase()
    }

    /// Lowercase extension groups for non-media kinds served from
    /// MediaStore.Files. Mirror the app's FileSystemEntryType mapping
    /// (local_storage_repository_io.dart / media_folder_screen.dart).
    private fun extensionFilterFor(type: String): Set<String>? = when (type) {
        "document" -> setOf(
            "pdf", "doc", "docx", "odt", "rtf", "txt", "md", "log",
            "xls", "xlsx", "ods", "csv", "ppt", "pptx", "odp",
        )
        "archive" -> setOf(
            "zip", "rar", "7z", "tar", "gz", "bz2", "xz", "tgz",
        )
        "app" -> setOf(
            "apk", "apks", "xapk", "apkm", "aab", "app", "exe", "deb",
        )
        else -> null
    }

    private fun hasHiddenSegment(path: String): Boolean {
        return path.split('/').any { it.length > 1 && it.startsWith(".") }
    }

    @Suppress("DEPRECATION")
    private fun mediaStoreUriFor(type: String) = when (type) {
        "image" -> typeImageUri()
        "video" -> MediaStore.Video.Media.EXTERNAL_CONTENT_URI
        "audio" -> MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
        "document", "archive", "app" ->
            MediaStore.Files.getContentUri(MediaStore.VOLUME_EXTERNAL)
        else -> null
    }

    private fun typeImageUri() = MediaStore.Images.Media.EXTERNAL_CONTENT_URI

    @Suppress("DEPRECATION")
    private fun countMedia(type: String, path: String): Long {
        val uri = mediaStoreUriFor(type) ?: return 0L

        val dataColumn = MediaStore.MediaColumns.DATA
        // Count rows inside the folder subtree, excluding hidden segments
        // (same parity as queryMedia's hasHiddenSegment filter).
        val selection = "($dataColumn = ? OR $dataColumn LIKE ?) AND $dataColumn NOT LIKE ?"
        val selectionArgs = arrayOf(path, "$path/%", "%/.%")

        val rows = queryMediaRows(uri, selection, selectionArgs, extensionFilterFor(type))
        return rows.size.toLong()
    }

    @Suppress("DEPRECATION")
    private fun getThumbnail(path: String, maxWidth: Int): ByteArray? {
        return try {
            if (isVideoExtension(extensionOf(path))) {
                // Videos still need MediaStore / the video thumbnail APIs.
                val uri = mediaStoreContentUriFor(path) ?: return null
                val bitmap = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    contentResolver.loadThumbnail(
                        uri,
                        android.util.Size(maxWidth, maxWidth),
                        null,
                    )
                } else {
                    @Suppress("DEPRECATION")
                    MediaStore.Video.Thumbnails.getThumbnail(
                        contentResolver,
                        ContentUris.parseId(uri),
                        MediaStore.Video.Thumbnails.MINI_KIND,
                        null,
                    )
                } ?: return null
                ByteArrayOutputStream().use { stream ->
                    bitmap.compress(Bitmap.CompressFormat.JPEG, 92, stream)
                    stream.toByteArray()
                }
            } else {
                // Decode the real file directly. Files written straight to disk
                // (e.g. saved wallpapers) are not re-indexed by MediaStore, so
                // its cached thumbnail can be stale/wrong. Reading the bytes
                // ourselves always reflects the current file content.
                val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
                BitmapFactory.decodeFile(path, bounds)
                val rawW = bounds.outWidth
                val rawH = bounds.outHeight
                if (rawW <= 0 || rawH <= 0) return null
                val larger = if (rawW > rawH) rawW else rawH
                val scale = if (larger > maxWidth) larger / maxWidth else 1
                val decode = BitmapFactory.Options().apply { inSampleSize = scale }
                val bitmap = BitmapFactory.decodeFile(path, decode) ?: return null
                ByteArrayOutputStream().use { stream ->
                    bitmap.compress(Bitmap.CompressFormat.JPEG, 92, stream)
                    stream.toByteArray()
                }
            }
        } catch (error: Exception) {
            null
        }
    }

    /// Resolves a filesystem path to its MediaStore content URI (image or
    /// video collection) so the OS thumbnail APIs can read it. Returns null
    /// when the file is not indexed by MediaStore.
    @Suppress("DEPRECATION")
    private fun mediaStoreContentUriFor(path: String): Uri? {
        val collection = if (isVideoExtension(extensionOf(path))) {
            MediaStore.Video.Media.EXTERNAL_CONTENT_URI
        } else {
            MediaStore.Images.Media.EXTERNAL_CONTENT_URI
        }
        val projection = arrayOf(MediaStore.MediaColumns._ID)
        val selection = "${MediaStore.MediaColumns.DATA} = ?"
        contentResolver.query(collection, projection, selection, arrayOf(path), null)
            ?.use { cursor ->
                if (cursor.moveToFirst()) {
                    val id = cursor.getLong(
                        cursor.getColumnIndexOrThrow(MediaStore.MediaColumns._ID),
                    )
                    return ContentUris.withAppendedId(collection, id)
                }
            }
        return null
    }

    private fun isVideoExtension(ext: String): Boolean {
        return ext in setOf(
            "mp4", "avi", "mov", "mkv", "wmv", "flv", "webm", "m4v", "3gp",
        )
    }

    private fun getApkIcon(path: String): ByteArray? {
        return try {
            val packageInfo = getPackageArchiveInfo(path) ?: return null
            val appInfo = packageInfo.applicationInfo ?: return null
            appInfo.sourceDir = path
            appInfo.publicSourceDir = path
            val drawable = appInfo.loadIcon(packageManager)
            val bitmap = drawableToBitmap(drawable)
            ByteArrayOutputStream().use { stream ->
                bitmap.compress(Bitmap.CompressFormat.PNG, 100, stream)
                stream.toByteArray()
            }
        } catch (error: Exception) {
            null
        }
    }

    private fun listInstalledApps(): List<Map<String, Any?>> {
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            PackageManager.PackageInfoFlags.of(0)
        } else {
            null
        }
        var packageInfos = try {
            if (flags != null) {
                @Suppress("DEPRECATION")
                packageManager.getInstalledPackages(flags)
            } else {
                @Suppress("DEPRECATION")
                packageManager.getInstalledPackages(0)
            }
        } catch (error: Exception) {
            Log.e("AppManager", "getInstalledPackages failed", error)
            emptyList()
        }

        if (packageInfos.isEmpty()) {
            val launcherIntent = Intent(Intent.ACTION_MAIN).apply {
                addCategory(Intent.CATEGORY_LAUNCHER)
            }
            val resolved = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.queryIntentActivities(
                    launcherIntent,
                    PackageManager.ResolveInfoFlags.of(0),
                )
            } else {
                @Suppress("DEPRECATION")
                packageManager.queryIntentActivities(launcherIntent, 0)
            }
            val packageNames = resolved.mapNotNull { it.activityInfo?.packageName }.toSet()
            packageInfos = packageNames.mapNotNull { packageName ->
                try {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        packageManager.getPackageInfo(
                            packageName,
                            PackageManager.PackageInfoFlags.of(0),
                        )
                    } else {
                        @Suppress("DEPRECATION")
                        packageManager.getPackageInfo(packageName, 0)
                    }
                } catch (_: Exception) {
                    null
                }
            }
        }

        Log.i("AppManager", "Found ${packageInfos.size} installed packages")
        return packageInfos.mapNotNull { packageInfo ->
            val applicationInfo = packageInfo.applicationInfo ?: return@mapNotNull null
            val label = try {
                applicationInfo.loadLabel(packageManager).toString()
            } catch (_: Exception) {
                packageInfo.packageName
            }
            val sourceFile = applicationInfo.sourceDir?.let(::File)
            val isSystem = (applicationInfo.flags and android.content.pm.ApplicationInfo.FLAG_SYSTEM) != 0

            mapOf<String, Any?>(
                "packageName" to packageInfo.packageName,
                "label" to label,
                "versionName" to (packageInfo.versionName ?: ""),
                "versionCode" to if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                    packageInfo.longVersionCode
                } else {
                    @Suppress("DEPRECATION")
                    packageInfo.versionCode.toLong()
                },
                "targetSdk" to applicationInfo.targetSdkVersion,
                "sourceDir" to (applicationInfo.sourceDir ?: ""),
                "size" to (sourceFile?.length() ?: 0L),
                "system" to isSystem,
                "signMd5" to getSignMd5(packageInfo),
            )
        }
    }

    private fun getInstalledAppIcon(packageName: String): String? {
        return try {
            val applicationInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.getApplicationInfo(packageName, PackageManager.ApplicationInfoFlags.of(0))
            } else {
                @Suppress("DEPRECATION")
                packageManager.getApplicationInfo(packageName, 0)
            }
            val drawable = applicationInfo.loadIcon(packageManager)
            val bytes = ByteArrayOutputStream().use { stream ->
                drawableToBitmap(drawable).compress(Bitmap.CompressFormat.PNG, 90, stream)
                stream.toByteArray()
            }
            android.util.Base64.encodeToString(bytes, android.util.Base64.NO_WRAP)
        } catch (_: Exception) {
            null
        }
    }

    private fun getSignMd5(packageInfo: PackageInfo): String {
        return try {
            val signatures = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                val signingInfo = packageInfo.signingInfo ?: return ""
                if (signingInfo.hasMultipleSigners()) signingInfo.apkContentsSigners else signingInfo.signingCertificateHistory
            } else {
                @Suppress("DEPRECATION")
                packageInfo.signatures ?: emptyArray()
            }
            val certificate = signatures.firstOrNull() ?: return ""
            val digest = MessageDigest.getInstance("MD5").digest(certificate.toByteArray())
            digest.joinToString(":") { byte -> "%02X".format(byte.toInt() and 0xff) }
        } catch (_: Exception) {
            ""
        }
    }

    private fun launchApp(packageName: String): Boolean {
        val intent = packageManager.getLaunchIntentForPackage(packageName) ?: return false
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        startActivity(intent)
        return true
    }

    private fun uninstallApp(packageName: String) {
        val intent = Intent(Intent.ACTION_DELETE, Uri.parse("package:$packageName"))
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        startActivity(intent)
    }

    private fun backupApp(packageName: String): Map<String, Any?> {
        val applicationInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            packageManager.getApplicationInfo(packageName, PackageManager.ApplicationInfoFlags.of(0))
        } else {
            @Suppress("DEPRECATION")
            packageManager.getApplicationInfo(packageName, 0)
        }
        val label = try {
            applicationInfo.loadLabel(packageManager).toString()
        } catch (_: Exception) {
            packageName
        }
        val safeLabel = label.replace(Regex("[^A-Za-z0-9._-]"), "_")
        val safePackage = packageName.replace(Regex("[^A-Za-z0-9._-]"), "_")
        val backupDir = File(
            Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS),
            "File Explorer/App Backups/$safeLabel",
        )
        backupDir.mkdirs()

        val baseSource = File(applicationInfo.sourceDir)
        val baseTarget = File(backupDir, "$safePackage-base.apk")
        baseSource.copyTo(baseTarget, overwrite = true)

        applicationInfo.splitSourceDirs?.forEachIndexed { index, splitSource ->
            val source = File(splitSource)
            val splitName = source.name.ifBlank { "split-$index.apk" }
            source.copyTo(File(backupDir, splitName), overwrite = true)
        }

        MediaScannerConnection.scanFile(this, arrayOf(backupDir.absolutePath), null, null)
        return mapOf("path" to backupDir.absolutePath)
    }

    private fun setWallpaper(path: String): Boolean {
        return try {
            val bitmap = BitmapFactory.decodeFile(path) ?: return false
            WallpaperManager.getInstance(this).setBitmap(bitmap)
            true
        } catch (error: Exception) {
            false
        }
    }

    /// Copies the current home and lock wallpapers into `File Explorer/Wallpaper`,
    /// preserving the original image bytes (no re-encoding). Returns a map with
    /// `directory`, `home`, and `lock` saved paths (null when unavailable).
    private fun saveCurrentWallpapers(): Map<String, Any?> {
        val wm = WallpaperManager.getInstance(this)
        val dir = File(Environment.getExternalStorageDirectory(), "File Explorer/Wallpaper")
        dir.mkdirs()
        val result = mutableMapOf<String, Any?>()
        result["directory"] = dir.absolutePath
        result["home"] = copyWallpaper(wm, WallpaperManager.FLAG_SYSTEM, dir, "home")
        result["lock"] = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            copyWallpaper(wm, WallpaperManager.FLAG_LOCK, dir, "lock")
        } else {
            null
        }
        return result
    }

    /// Saves the wallpaper for [which] (FLAG_SYSTEM / FLAG_LOCK) into [dir] as
    /// `<prefix>_wallpaper.<ext>`. On API 24+ it first tries to copy the real
    /// wallpaper file byte-for-byte (zero quality loss); if that is unavailable
    /// or blocked, the home screen falls back to the drawable encoded as a
    /// lossless PNG.
    private fun copyWallpaper(
        wm: WallpaperManager,
        which: Int,
        dir: File,
        prefix: String,
    ): String? {
        var path: String? = null
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            val obj = try {
                wm.getWallpaperFile(which)
            } catch (error: Exception) {
                Log.e("SaveWallpaper", "getWallpaperFile threw which=$which", error)
                null
            }
            val input = when {
                obj is java.io.File -> try {
                    FileInputStream(obj)
                } catch (error: Exception) {
                    Log.e("SaveWallpaper", "open file failed which=$which", error)
                    null
                }
                obj is ParcelFileDescriptor -> try {
                    FileInputStream(obj.fileDescriptor)
                } catch (error: Exception) {
                    Log.e("SaveWallpaper", "open pfd failed which=$which", error)
                    null
                }
                else -> null
            }
            if (input != null) {
                try {
                    val header = ByteArray(8)
                    val n = input.read(header)
                    val ext = when {
                        n >= 3 && header[0] == 0xFF.toByte() && header[1] == 0xD8.toByte() && header[2] == 0xFF.toByte() -> "jpg"
                        n >= 4 && header[0] == 0x89.toByte() && header[1] == 0x50.toByte() && header[2] == 0x4E.toByte() && header[3] == 0x47.toByte() -> "png"
                        else -> "png"
                    }
                    val dest = File(dir, "${prefix}_wallpaper.$ext")
                    val output = FileOutputStream(dest)
                    try {
                        if (n > 0) output.write(header, 0, n)
                        val buffer = ByteArray(8192)
                        var read = input.read(buffer)
                        while (read >= 0) {
                            output.write(buffer, 0, read)
                            read = input.read(buffer)
                        }
                    } finally {
                        try {
                            input.close()
                        } catch (_: Exception) {
                        }
                        try {
                            output.close()
                        } catch (_: Exception) {
                        }
                    }
                    path = dest.absolutePath
                    Log.i("SaveWallpaper", "saved (file) which=$which -> $path")
                } catch (error: Exception) {
                    Log.e("SaveWallpaper", "copy failed which=$which", error)
                }
            } else {
                Log.d("SaveWallpaper", "getWallpaperFile null/unreadable which=$which")
            }
        }
        // Home fallback: drawable -> lossless PNG (works even when the file is blocked).
        if (path == null && which == WallpaperManager.FLAG_SYSTEM) {
            try {
                val drawable = wm.getDrawable() ?: run {
                    Log.d("SaveWallpaper", "getDrawable() returned null (likely live wallpaper)")
                    return null
                }
                val bitmap = (drawable as? BitmapDrawable)?.bitmap ?: run {
                    Log.d("SaveWallpaper", "drawable not a BitmapDrawable")
                    return null
                }
                val dest = File(dir, "${prefix}_wallpaper.png")
                val output = FileOutputStream(dest)
                try {
                    bitmap.compress(Bitmap.CompressFormat.PNG, 100, output)
                } finally {
                    try {
                        output.close()
                    } catch (_: Exception) {
                    }
                }
                path = dest.absolutePath
                Log.i("SaveWallpaper", "saved (drawable) which=$which -> $path")
            } catch (error: Exception) {
                Log.e("SaveWallpaper", "drawable fallback failed", error)
            }
        }
        return path
    }

    private fun shareFile(path: String, mimeType: String): Boolean {
        return try {
            val file = File(path)
            if (!file.isFile) {
                return false
            }

            val uri = contentUriFor(file)
            val sendIntent = Intent(Intent.ACTION_SEND).apply {
                type = mimeType
                putExtra(Intent.EXTRA_STREAM, uri)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            val chooser = Intent.createChooser(sendIntent, "Share image").apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(chooser)
            true
        } catch (error: Exception) {
            false
        }
    }

    private fun openFileWithSystem(path: String, mimeType: String): Pair<Boolean, String> {
        return try {
            val file = File(path)
            if (!file.isFile) {
                return false to "File not found: $path"
            }

            val uri = contentUriFor(file)
            val viewIntent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, mimeType)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            val chooser = Intent.createChooser(viewIntent, "Open with").apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(chooser)
            true to ""
        } catch (error: ActivityNotFoundException) {
            false to "No app can open this file type"
        } catch (error: Exception) {
            false to (error.message ?: "Could not open file")
        }
    }

    /// Builds a shareable content URI for [file]. If the file lives outside the
    /// FileProvider's configured roots (e.g. `Directory.systemTemp` on some
    /// devices), copies it into the app cache dir and shares the copy so the
    /// recipient can read it.
    private fun contentUriFor(file: File): Uri {
        return try {
            FileProvider.getUriForFile(
                this,
                "${applicationContext.packageName}.fileprovider",
                file,
            )
        } catch (error: IllegalArgumentException) {
            val cacheCopy = File(
                cacheDir,
                "shared_${System.currentTimeMillis()}_${file.name}",
            )
            file.copyTo(cacheCopy, overwrite = true)
            FileProvider.getUriForFile(
                this,
                "${applicationContext.packageName}.fileprovider",
                cacheCopy,
            )
        }
    }

    @Suppress("DEPRECATION")
    private fun getPackageArchiveInfo(path: String): PackageInfo? {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            packageManager.getPackageArchiveInfo(
                path,
                PackageManager.PackageInfoFlags.of(0),
            )
        } else {
            packageManager.getPackageArchiveInfo(path, 0)
        }
    }

    /// Saves a PNG into the public Downloads/QRCodes collection so it is visible
    /// in the system Downloads app and gallery (MediaStore on API 29+, public
    /// Downloads directory on older versions).
    private fun saveImageToDownloads(bytes: ByteArray, fileName: String): String {
        val resolver = contentResolver
        val relativeDir = "Download/QRCodes"
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val values = ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, fileName)
                put(MediaStore.MediaColumns.MIME_TYPE, "image/png")
                put(MediaStore.MediaColumns.RELATIVE_PATH, relativeDir)
                put(MediaStore.MediaColumns.IS_PENDING, 1)
            }
            val collection = MediaStore.Downloads.EXTERNAL_CONTENT_URI
            val uri = resolver.insert(collection, values)
                ?: throw IOException("Could not create MediaStore entry")
            resolver.openOutputStream(uri)?.use { stream ->
                stream.write(bytes)
            } ?: throw IOException("Could not open output stream")
            values.clear()
            values.put(MediaStore.MediaColumns.IS_PENDING, 0)
            resolver.update(uri, values, null, null)
            return "${Environment.getExternalStorageDirectory().absolutePath}/$relativeDir/$fileName"
        } else {
            val dir = Environment.getExternalStoragePublicDirectory(
                Environment.DIRECTORY_DOWNLOADS,
            )
            val target = File(dir, "QRCodes")
            if (!target.exists()) target.mkdirs()
            val file = File(target, fileName)
            file.writeBytes(bytes)
            return file.absolutePath
        }
    }

    private fun drawableToBitmap(drawable: Drawable): Bitmap {
        if (drawable is BitmapDrawable && drawable.bitmap != null) {
            return drawable.bitmap
        }

        val width = drawable.intrinsicWidth.takeIf { it > 0 } ?: 144
        val height = drawable.intrinsicHeight.takeIf { it > 0 } ?: 144
        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        drawable.setBounds(0, 0, canvas.width, canvas.height)
        drawable.draw(canvas)
        return bitmap
    }
}
