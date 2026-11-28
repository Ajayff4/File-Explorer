# Downloader (direct HTTP + media engine)

How URL-based downloads work after the 2026-11-15 direct-HTTP slice (which added
shared `http(s)://` file downloads in both flavors), plus the earlier media
engine work: pause/resume and UI polish, quality presets, bundled ffmpeg,
cookies, and the startup-crash fix. The direct engine is a `dart:io` HTTP client;
the media engine is yt-dlp via Chaquopy. The docs in this folder are the
implementation reference; the roadmap table lives in `../ROADMAP.md`.

## Problem

Users wanted to paste a link and download it directly inside the app, with
queueing, progress, and retry — the way ES File Explorer ships a downloader.
That covers two different jobs:

- **Direct files** — any `http(s)://` URL that points at a file. This is
  Play-safe and ships in both flavors.
- **Media sites** — YouTube / Instagram / Twitter / other pages that need
  extraction. The practical engine is `yt-dlp`, a Python program. Android has
  no Python runtime by default, so the app embeds one via **Chaquopy** (a Gradle
  plugin that bundles CPython + pip packages into the APK) and talks to it over
  Flutter platform channels. This engine is `universal`-only.

## Flavors

- `enableMediaDownloader` is a compile-time constant sourced from
  `bool.fromEnvironment('ENABLE_DOWNLOADER', defaultValue: true)`.
- Both flavors ship the Downloader screen, controller, Drift history, and
  `HttpDirectDownloadEngine`.
- `createDownloadEngine()` returns
  `RoutingDownloadEngine(direct: HttpDirectDownloadEngine(), media: enableMediaDownloader ? PlatformMediaDownloadEngine() : null)`.
- With the flag off, the Media toggle, cookies row, and engine updater are
  hidden; a media task (from old persisted data, a restored universal backup,
  or direct API use) fails with `Media downloads are not available in this
  build`.

## Architecture

```
DownloaderScreen  (lib/features/downloader/presentation/downloader_screen.dart)
  └─ downloaderControllerProvider
       └─ DownloaderController (StateNotifier, lib/features/downloader/.../downloader_controller.dart)
            ├─ DownloadTaskStore   → Drift (DownloadTaskRows, feature-local DownloaderDatabase)
            ├─ DownloaderSettingsStore → Drift SettingRows (max concurrent, output dir)
            └─ DownloadEngine      → createDownloadEngine()  (io/stub conditional import)
                 ├─ Android:  RoutingDownloadEngine
                 │     ├─ DownloadMediaType.file → HttpDirectDownloadEngine (dart:io)
                 │     └─ video/audio → PlatformMediaDownloadEngine → MethodChannel / EventChannel
                 │                        └─ DownloaderBridge.kt → Chaquopy Python 3.12
                 │                              └─ src/universal/python/downloader.py → yt-dlp
                 └─ else:    FakeDownloadEngine  (dev/tests only)
```

- `DownloadTask` (domain entity) models one queued/running/paused/completed/
  failed/cancelled download with a `DownloadProgress` (transferred, total,
  speed) and a `DownloadQuality` (auto/480p/720p/1080p/max).
- `DownloaderState` derives active/finished counts and stats from the task list.
- Settings persist the max-concurrent-downloads limit and the output directory.

## The Dart side

### Domain & repository seams

| File | Purpose |
| --- | --- |
| `domain/entities/download_task.dart` | `DownloadTask`, `DownloadProgress`, `DownloadMediaType` (video/audio/file; `mediaTypes` = video+audio), `DownloadQuality` (auto/480p/720p/1080p/max), `DownloadTaskStatus` (+ label). |
| `domain/repositories/download_engine.dart` | Shared `DownloadEngine` interface: `events()`, `resolve()`, `start()`, `pause()`, `resume()`, `cancel()`, `hasCookies`/`importCookies`/`clearCookies`. `DownloaderEvent`/`MediaInfo` payloads. |
| `domain/repositories/media_download_engine.dart` | `MediaDownloadEngine` adds `checkUpdate`/`applyUpdate`; `MediaEngineUpdateInfo`/`MediaEngineApplyResult`. |
| `domain/repositories/direct_download_engine.dart` | `DirectDownloadEngine`: `events()`, `start()`, `cancel()`, `pause()`, `resume()`. |
| `domain/repositories/download_task_store.dart` | `DownloadTaskStore` (load/save/delete). |
| `domain/repositories/downloader_settings_store.dart` | `DownloaderSettings` + `DownloaderSettingsStore`. |
| `data/repositories/http_direct_download_engine.dart` | Direct HTTP/HTTPS engine: `dart:io` `HttpClient`, redirects, Range resume, Content-Disposition/RFC 5987 names, unique-name reservations, partial-file cleanup. |
| `data/repositories/routing_download_engine.dart` | Routes `file` → direct engine and video/audio → optional media engine; merges both event streams. |
| `data/repositories/platform_media_download_engine.dart` | Media engine: MethodChannel `com.ajayff4.fileexplorer/downloader`, EventChannel `.../downloader/events`. |
| `data/repositories/fake_download_engine.dart` | Non-Android stand-in streaming synthetic progress (supports pause/resume). |
| `data/repositories/drift_download_task_store.dart` | Drift persistence of tasks. |
| `data/repositories/drift_downloader_settings_store.dart` | Drift persistence of settings (keys `downloader.*`). |
| `data/repositories/in_memory_*` | In-memory variants for tests. |
| `data/repositories/download_engine_io.dart` / `_stub.dart` | Conditional factory: Android `RoutingDownloadEngine`, otherwise `FakeDownloadEngine`. |
| `data/repositories/*_provider.dart` | Riverpod providers wiring stores + engine. |
| `presentation/controllers/downloader_controller.dart` | `DownloaderController`/`DownloaderState`/provider. |
| `presentation/downloader_visuals.dart` | Shared icon/color/speed/datetime helpers for the UI. |
| `presentation/downloader_screen.dart` | The full downloader screen. |
| `presentation/download_browse_screen.dart` | The dedicated pushed browse view (`/downloader/browse`). |
| `presentation/download_entry_grid.dart` | Shared grid widget (thumbnails/icons, 4–8 responsive columns) used by the browse view and the change-folder picker. |

### Controller behavior

- `enqueue(url, mediaType, {quality})` creates a queued task, persists it, then
  starts it if concurrency allows (`maxConcurrentDownloads`, default 1, clamp
  1–16). The chosen `DownloadQuality` is persisted on the row and forwarded to
  the engine. `DownloadMediaType.file` routes to the direct engine; a
  `standard` build only offers this mode.
- `initialize()` subscribes to `engine.events()` **first**, before loading
  settings/tasks, and wraps both store loads in try/catch. A broken or corrupt
  database must never prevent event delivery or the task lifecycle — this was
  the fix for downloads appearing permanently stuck at "Downloading".
- `_startIfReady` marks the task running and calls `engine.start(...)`; errors
  from the engine surface as a failed task.
- Events from `engine.events()` (`resolved`, `progress`, `paused`, `completed`,
  `failed`, `cancelled`) update the matching task by `taskId`. Progress events also bump
  the status to running so a resumed download re-shows progress.
- `pause(taskId)` / `resume(taskId)`: the media engine pauses its worker in
  place (connection stays alive); the direct engine stops the stream and
  resumes with a `Range` request. Pausing a finished task is ignored.
- `cancel(taskId)` calls `engine.cancel` for running **and** paused tasks and
  marks the task cancelled. The media engine wakes any blocked pause event; the
  direct engine aborts the response and deletes the partial file.
- `retry(taskId)` re-queues a failed task (clears the failure message).
- `clearFinished()` drops completed/failed/cancelled tasks and their rows.
- Restored persisted tasks that were `running` or `paused` are normalized to
  failed with the message "Download interrupted before completion" (the engine
  process died with the app; resuming is not supported).
- Finished downloads expose `Move to` (queues a transfer `move` operation),
  `Open folder`, and `Browse` via a polished kebab menu on the card; finished
  tasks also show their completion datetime and a copy-error action on failure.
- `Open folder`/`Browse` push `DownloadBrowseScreen` (a grid of folder
  contents); the change-folder picker also renders folders as a grid. Both
  reuse `DownloadEntryGrid`.

## The direct HTTP engine

`HttpDirectDownloadEngine` is pure Dart and ships in both flavors:

- Validates `http`/`https`, follows up to five redirects, and sends a
  `File Explorer/1.0` user agent.
- Derives the filename from `Content-Disposition` (`filename*` RFC 5987 and
  quoted/plain `filename`), then the final redirect path, then the URL path;
  sanitizes path separators/reserved characters and reserves names so two
  concurrent downloads cannot write the same file.
- Streams chunks to an `IOSink`, emitting throttled progress/speed events
  (250 ms default; tests use a shorter interval).
- Pause/resume uses `Range: bytes=<transferred>-`; on `416` it restarts from
  zero, and if the server ignores Range (returns `200`) it overwrites from zero
  rather than appending.
- Cancel, failure, and dispose delete the partial file; every terminal path
  releases the filename reservation.
- Content-encoded responses skip the `Content-Length` completeness check
  because the decompressed byte count does not match the wire length.
- `RoutingDownloadEngine` keeps a task-id → engine map so pause/resume/cancel
  reach the right engine and forwards both event streams as one.

## The Android side

### Gradle (Chaquopy)

- Plugin `com.chaquo.python` v17.0.0 applied in `android/settings.gradle`
  (`apply false`) and `android/app/build.gradle`; it is skipped when only the
  `standard` flavor is built.
- `chaquopy { productFlavors { universal { version "3.12"; extractPackages("yt_dlp_plugins"); pip { install "yt-dlp" } } } }`.
  Python 3.12 is used so the build host's local `python3.12` satisfies
  Chaquopy's build-Python requirement (3.13 has no host interpreter here).
- The plugin is applied only when a build includes the `universal` variant;
  a `standard`-only task list skips Chaquopy entirely so no Python/Chaquopy
  payload lands in the Play Store APK. Build flavors explicitly for release.
- Only 64-bit ABIs are built (`arm64-v8a`, `x86_64`) because Chaquopy ships
  CPython for 64-bit ABIs only. `disable-abi-filtering=true` is set in
  `android/gradle.properties` so Flutter's ABI auto-config does not re-add
  `armeabi-v7a`, which would fail the variant with "Python 3.12 is not
  available for the ABI 'armeabi-v7a'".
- `minSdk` raised to 24 (Chaquopy requirement).

### Python module (`android/app/src/universal/python/downloader.py`)

Pure-python wrapper around `yt-dlp`, imported by name `downloader`:

- `resolve(url, media_type)` — metadata (title/thumbnail/duration/isPlaylist)
  via `extract_info(download=False)`.
- `start(task_id, url, media_type, output_dir, quality="auto",
  audio_format="original", playlist=False)` — spawns a daemon worker thread
  running `yt-dlp` with a progress hook.
- **Format selection** (`_format_for`): audio uses `bestaudio/best`; a
  height-cap preset (480p/720p/1080p) prefers a single progressive
  `best[height<=H][ext=mp4]` file and falls back to merged
  `bestvideo[height<=H]+bestaudio` (which needs ffmpeg); `max` uses
  `best[ext=mp4]/bestvideo+bestaudio/best`; `auto` uses `best[ext=mp4]/best`.
- **ffmpeg** (`_ffmpeg_location`): the LGPL binary ships as
  `src/universal/jniLibs/arm64-v8a/libffmpeg.so` (declared as a native library
  so Android 10+ can execute it from `nativeLibraryDir`). `DownloaderBridge`
  passes that path to `set_ffmpeg_path`; the Python resolver priority is
  `IMAGEIO_FFMPEG_EXE` (test harness) → bundled native-library path → legacy
  app-storage paths → system `PATH` → `imageio-ffmpeg`'s bundled copy. yt-dlp
  still works without it for single progressive files.
- **ffmpeg licensing** — the bundled binary is a **pure-LGPL 2.1** build (FFmpeg
  7.1 cross-compiled with Zig 0.13.0 for `aarch64-linux-musl`,
  `--disable-gpl --disable-nonfree`, only LGPL-compatible components; stripped
  to ~15 MB, fully static so it runs on Android). It does **not** include
  x264/x265/xvid/vid.stab or any GPL component. yt-dlp uses it to remux/merge
  download streams; the video merger's incompatible-input fallback re-encodes
  clips to MPEG-4/AAC with ffmpeg's built-in `mpeg4`/`aac` encoders. The
  LGPL-2.1 text and provenance/build config ship in
  `android/app/src/universal/assets/ffmpeg/LGPL-2.1.txt` + `PROVENANCE.md`.
  Earlier builds used a johnvansickle.com GPLv3 binary (`--enable-gpl
  --enable-version3`), which imposed GPL obligations; swapped out 2026-08-19.
- `pause(task_id)` / `resume(task_id)` — per-task `threading.Event` pause flags.
  The progress hook calls `event.wait()` while paused, stalling the worker
  thread **in place** so the yt-dlp connection stays alive; resume sets the
  event and the download continues seamlessly (no restart, no re-download).
- `cancel(task_id)` — sets a cancellation token **and** wakes any blocked pause
  event, so a paused download aborts immediately instead of hanging on the hook.
- Events (`resolved`/`progress`/`paused`/`completed`/`failed`/`cancelled`) are appended
  to an in-process queue; `drain()` returns and clears it.
- `_debug(msg)` appends timestamped lines to `files/downloader_debug.log`
  (diagnostic aid; harmless if absent).
- `check_update()` / `apply_update()` — query PyPI for the latest `yt-dlp`
  release and optionally download its wheel into app-private storage
  (`files/ytdlp_updates/`) to supersede the bundled version for the session.
  Versions are PEP 440-normalized (`_normalize_version`) so the installed and
  latest strings render identically when equal (yt-dlp's `__version__` keeps
  leading zeros like `2026.07.04`, PyPI returns `2026.7.4`); comparison uses
  integer `_version_tuple`s.

### Kotlin bridge (`DownloaderBridge.kt`)

`MainActivity` calls `maybeSetupDownloaderBridge(...)`; the universal-only
`src/universal/.../DownloaderBridge.kt` starts Chaquopy and registers the
channels. The standard flavor compiles a no-op with the same function name.

- MethodChannel `.../downloader`: `resolve`, `start`, `pause`, `resume`,
  `cancel`, `import_cookies`, `clear_cookies`, `has_cookies`,
  `check_update`, `apply_update`. Heavy work is off the main thread; results
  are marshalled back with `unbox()` so Chaquopy `PyObject` values become
  codec-safe primitives.
- EventChannel `.../downloader/events`: a `Handler` polls `drain()` every
  150 ms while listening and forwards each event map to Dart, converting
  values through `unbox()` (bool/int/float/string/None → codec types).
- The bridge passes `nativeLibraryDir/libffmpeg.so` to Python via
  `set_ffmpeg_path`; no writable-storage extraction is needed.
- Diagnostic `Log.d("DownloaderDebug", ...)` lines mark `start` calls, event
  subscription/cancel, and drained events.

## Persistence

- Download history is feature-local: `DownloaderDatabase` in
  `lib/features/downloader/data/downloader_database.dart`, schema `1`, stored
  as `downloader.sqlite` beside the shared app database.
- `DownloadTaskRows` contains `mediaType` (0 video, 1 audio, 2 file),
  nullable `quality`, `audioFormat`, `playlist`, status, progress, filename,
  failure message, and timestamps. Existing rows keep their indices; no Drift
  migration was required for direct-file tasks.
- History backup treats the downloader as a sidecar through
  `DownloaderBackupBackend`, registered from `downloaderDatabaseProvider`.
  Backup/restore copies the snapshot and validates schema `1`.
- Task rows are written on every state change (`_replaceTask`), so restarting
  the app restores the full history.
- Settings remain in the shared `SettingRows` table under `downloader.*` keys
  (`max_concurrent_downloads`, `output_directory`).

## Concurrency & queueing

- `maxConcurrentDownloads` gates how many tasks may be `running` at once.
- When a running task finishes/fails/cancels, `_tryStartNext()` starts the next
  queued task.
- One engine per app. The routing layer selects the direct or media engine per
  task id; the direct engine replaces any in-flight run for the same id and the
  media engine tracks active workers so duplicate starts are no-ops.

## Tests

`test/features/downloader/downloader_controller_test.dart` covers:
- enqueue → running → completed with progress/filename/title,
- failure mapping + clear-finished,
- retry without stale failure message,
- cancel through the engine,
- pause, resume, ignore-pause-on-failed, cancel-paused,
- concurrency cap (2 of 4 start) and next-start-on-finish,
- persistence restore (completed) and interrupted-running/-paused → failed,
- settings update/persist and load on initialize.

The Python side has an integration matrix (`tool/downloader_integration_test.py`
+ `run_downloader_test.sh`) that runs `resolve`/`start` end-to-end against a
battery of public sites inside a venv (with `imageio-ffmpeg` providing ffmpeg),
covering quality presets.

Run the downloader tests with:

```bash
flutter test test/features/downloader
```

## Verification status

Update 2026-11-15 (direct HTTP slice):

- `flutter analyze` — clean except the pre-existing info lint in
  `lib/shared/config/storage_config.dart`.
- `flutter test` — 293 pass, 2 skipped, 1 pre-existing unrelated failure
  (`nearby_share_screen_test`).
- Direct engine tests (9) cover completion, `Content-Disposition`, RFC 5987,
  redirect filenames, concurrent same-name files, HTTP failure cleanup,
  non-HTTP rejection, cancel cleanup, and pause/resume without data duplication;
  routing tests (5) cover direct/media selection, missing media engine, event
  forwarding, and cookies/resolve passthrough.
- Both debug flavors build; release `standard` was inspected and contains no
  `libffmpeg.so`, Python/Chaquopy libs, `yt-dlp`/media-engine strings, or
  `…/downloader` channel. The direct downloader UI/DB intentionally ships.
- **Untested on device:** no Android device was connected this session.

Earlier media-engine verification:

- `flutter build apk --debug` — succeeds with yt-dlp bundled via Chaquopy.
- Integration matrix (`tool/run_downloader_test.sh`) — all sites in the battery
  resolve and download.
- Live end-to-end verified on a real device (2026-08-14, wireless debug): a
  YouTube link pasted in the downloader progressed to completion through the
  Chaquopy ↔ Dart bridge.
- 2026-08-19 regression pass on a real device: after a fresh clean rebuild +
  uninstall/reinstall (wiping a corrupt pre-v9 DB), startup shows no
  `SqliteException`/`duplicate column name: quality`, and a live YouTube Short
  download completed end-to-end with the persisted task marked `completed`
  (previously stuck at "Downloading").

## Limitations

The downloader depends entirely on what `yt-dlp` can resolve and download, so
support is not universal:

- **Site support varies** — the downloader resolves what `yt-dlp` (plus the
  vendored Threads plugin) can handle. Threads (`threads.com` / `threads.net`)
  is supported via a bundled community extractor plugin; any other site without
  a working extractor will fail with an "Unsupported URL" style message.
- **Playlists are opt-in** — the Playlist toggle removes `noplaylist`; leave it
  off to download only the linked item.
- **Quality caps are height ceilings, not exact resolutions** — a 480p preset
  selects the best available stream at or under 480p; a source capped lower
  yields that lower stream, and `max`/auto rely on what the site exposes.
- **Audio conversion is limited** — audio uses `bestaudio/best`; the MP3 option
  runs yt-dlp's `FFmpegExtractAudio` postprocessor with the bundled FFmpeg.
  Other containers/codecs are not offered.
- **DRM / logged-in content** — DRM-protected or age/login-gated content that
  requires cookies or decryption keys will fail.
- **Rotation changes** — yt-dlp extractors can break when a site changes its
  API; fixes arrive by updating the bundled `yt-dlp` wheel.
- **Network & storage** — media downloads pause in place and resume the same
  blocked worker; direct downloads pause and resume with an HTTP `Range`
  request. A connection that drops without a pause still surfaces as a failed
  task and is left to retry; there is no automatic background reconnect.

## Follow-ups (see `../ROADMAP.md`)

- Playlist/`noplaylist` handling refinement.
- Resolve the `quality.name` vs numeric-key mismatch: Dart sends
  `DownloadQuality.name` (e.g. `p480`) but Python's `_format_for` height map
  keys on `480`/`720`/`1080`, so capped presets currently fall through to the
  `best[ext=mp4]/best` default — the caps only take effect when the value sent
  matches the map.
