# Changes

Progress log for the Flutter application.

## 2026-11-29

### Release 1.1.1
- Android version updated to 1.1.1 (build 3), with release packaging for the universal media-enabled app.

### Added
- **Photo-style media mosaics**: Images and Videos now use compact three-column square grids with tighter spacing and no filenames, while document-style media keep descriptive labels.
- **Polished file artwork and sharper thumbnails**: Explorer and media grids now use folded-page document icons with extension badges, DPR-aware thumbnail sizing, 92% native JPEG quality, and high-quality image filtering.
- **New Files timeline**: added a Home Tools entry and dedicated timeline that queries the newest MediaStore-indexed files, groups nearby additions by source folder and time period, shows thumbnails and counts, and opens the source folder in Explorer. It is separate from open-history Recents.
- **App Manager**: added All/User/System app tabs, app properties (version, size, package name, target SDK, signing MD5), launch/uninstall actions, APK backup for base and split APKs, installed-APK content browsing, and automatic list refresh when packages change or the app resumes.
- **Encryptor vault lock**: added an optional device-authentication gate for the encrypted-file list, independent of the whole-app lock.
- **Recycle bin opt-out**: added a Settings switch that keeps recycle-bin deletion enabled by default while allowing permanent delete when disabled.
- **Bottom Now Playing bar**: active audio and video playback remains controllable across app routes, with title, position, rewind/forward 10 seconds, play/pause, reopen-player action, and close action.
- **Home Tools media shortcuts**: added dedicated Audio Player and Video Player tools, plus a direct Video Merger tool with clip selection.
- **Audio folder vinyl artwork**: the Audio media-library list and grid now use theme-accented black vinyl disc icons instead of green folder icons.
- **Merge output formats**: the merge screen offers MP4, MKV, and MOV output extensions; MKV/MOV use the bundled FFmpeg re-encode path.

### Changed
- Android builds now use a single universal build with bundled FFmpeg and media-engine support; flavor-specific standard/universal branching has been removed.
- Delete operations now queue as recycle-bin moves by default; disabling the Recycle bin setting in Transfers restores permanent-delete behavior.
- Reopening an initialized audio or video controller skips re-initialization, preserving current position and play/pause state.
- Reused media controllers now notify the Now Playing surfaces whenever playback state or the active track changes.
- Black vinyl discs keep the same appearance in light and dark themes; the label and center use the active theme primary accent.

### Fixed
- Canceling Encryptor vault authentication no longer loops back into another prompt; the locked screen supports an explicit retry and back navigation.

### Verified
- Image mosaic, document-artwork, media-folder, and thumbnail widget tests pass for the redesigned media and Explorer surfaces.
- New Files timeline layout and card rendering were checked at a narrow widget-test viewport; the redesigned cards were visually verified on the connected Android device.
- App Manager list, lazy app icons, All/User/System tabs, properties, and live package-change refresh were tested on-device with Android.
- Encryptor vault authentication, canceled-prompt handling, and back navigation are covered by focused widget tests.
- Video merger UI and native merge flow were tested on-device with Android.
- Audio and video background playback, reopening at the current position, and bottom-bar controls are being tested on-device.
- Focused Flutter analysis passed for the updated media viewer, player state, Home tools, media library, and merge files.
- The updated debug APK, including the Encryptor vault lock, builds and installs successfully on the connected Android device.
- The universal debug APK builds and installs successfully on the connected Android device.

## 2026-11-15

### Added
- **Direct HTTP downloader in both flavors** (`http_direct_download_engine.dart`,
  `routing_download_engine.dart`): paste any `http(s)://` file URL into the
  Downloader and stream it to disk through the existing queue/history. Supports
  live progress/speed, pause/resume with a `Range` request, cancel with partial
  file cleanup, retry, concurrency limits, redirects, `Content-Disposition` and
  RFC 5987 filenames, redirect-path fallback, and unique filenames for concurrent
  same-name downloads.
- **Downloader entry points in `standard`**: Home tile/tool/menu, Core Features,
  `/downloader`, and `/downloader/browse` are now available in both flavors. The
  direct-file flow is shared; the Media mode toggle, cookies row, and media
  engine updater remain `universal`-only.
- Android cleartext HTTP is enabled (`usesCleartextTraffic="true"`) so plain
  `http://` download links work.

### Changed
- The compile-time `ENABLE_DOWNLOADER` define now gates only the media engine.
  `flavor_config.dart` exposes `enableMediaDownloader` and the downloader engine
  factory builds `RoutingDownloadEngine(direct: HttpDirectDownloadEngine(),
  media: enableMediaDownloader ? PlatformMediaDownloadEngine() : null)`.
- Renamed the media engine internals to generic symbols so `standard` builds
  carry no media-downloader names: `ChaquopyDownloadEngine` →
  `PlatformMediaDownloadEngine`, `YtDlpUpdateInfo`/`YtDlpApplyResult` →
  `MediaEngineUpdateInfo`/`MediaEngineApplyResult`, and the separate
  `MediaDownloadEngine` interface. The re-encode fallback protocol/classes were
  renamed to `allowReencodeFallback`/`ReencodeVideoMerger`.
- `DownloadMediaType.file` was added (stored as enum index `2`, no Drift schema
  migration needed); `mediaTypes` lists only video/audio for the Media UI.
- `DownloaderScreen` gained a Direct file / Media mode choice in `universal`;
  file tasks show a neutral subtitle and hide quality/audio/playlist controls.

### Fixed
- **App Manager uninstall**: removed the duplicate blue confirmation dialog; uninstall now opens only Android's native confirmation dialog.
- Direct downloads no longer trust a decompressed body's `Content-Length` when
  the response is content-encoded, discard aborted bodies without draining the
  full payload, and release filename reservations on completion/cancel/failure.
  Reusing a task id immediately after cancel no longer drops the replacement
  run's engine state.

### Verified
- `flutter analyze`: clean except the pre-existing info-level doc-comment lint
  in `lib/shared/config/storage_config.dart`.
- `flutter test`: 293 pass, 2 skipped, 1 pre-existing unrelated failure
  (`nearby_share_screen_test` asserts a stale "Nearby Share" title).
- `flutter build apk --debug --flavor standard --dart-define=ENABLE_DOWNLOADER=false`
  and `--flavor universal`: both succeed.
- Release `standard` build inspected: no `libffmpeg.so`, no Python/Chaquopy
  libraries or strings, no `yt-dlp`/media-engine strings, no `…/downloader`
  channel. `omx.ffmpeg.` (ExoPlayer codec name) and
  `PROVIDER_GOOGLE_YOUTUBE` (ML Kit barcode) remain from dependencies; the
  direct downloader UI/DB is intentionally present.
- **Untested on device:** no Android device was connected this session. Direct
  downloads, pause/resume, filename handling, and the standard/universal UI
  split still need a device pass.

## 2026-11-14

### Added
- **Video merger** (`features/media/`, `VideoMergerBridge.kt`): selecting two or
  more videos in Explorer exposes **Merge videos**, which opens a reorderable
  clip list with an output folder/name and queues the merge through the Transfer
  Station. The native `MediaExtractor`/`MediaMuxer` path validates video and
  audio formats and concatenates samples without re-encoding. When clips are
  incompatible, the `universal` flavor falls back to the LGPL FFmpeg that ships
  with its downloader bundle (MPEG-4/AAC, letterboxed to the first clip's
  size); `standard` has no media engine/FFmpeg by design, so it keeps the
  lossless path only and reports the incompatibility. Merges stream
  progress, can be cancelled, persist in transfer history, and rescan the
  output with MediaStore.
- **Rich file-type artwork** (`file_entry_visuals.dart`,
  `flutter_tabler_icons`): extension-letter badges are replaced with
  recognizable file-type glyphs and brand colors for documents, spreadsheets,
  presentations, code/languages, archives, media, apps, fonts, disk images, and
  encrypted files. Real thumbnails still win for images, videos, and apps;
  folders keep the folder icon in list, grid, search, archive, and action-sheet
  surfaces.
- **New-file presets** (`new_file_dialog.dart`): Explorer's **Blank file** flow
  accepts any extension and offers quick `.txt`, `.md`, `.tsx`, `.ts`, `.js`,
  `.jsx`, `.py`, `.json`, `.html`, `.css`, `.sql`, and `.sh` presets; the New
  file sheet labels the explicit `.docx`/`.xlsx`/`.pptx` types.

### Changed
- **FFmpeg ships as a native library**: the static LGPL binary moved from
  `src/universal/assets/ffmpeg/ffmpeg` to
  `src/universal/jniLibs/arm64-v8a/libffmpeg.so`, with an x86_64 debug copy in
  `src/universalDebug/jniLibs` for emulator testing. It is now executed from
  `nativeLibraryDir`, because Android 10+ blocks `exec()` of files in the
  writable app home. `useLegacyPackaging` is enabled for the universal flavor
  so the binary is extracted at install; `downloader.py` receives the new path
  through `set_ffmpeg_path`. `PROVENANCE.md` documents the new layout and the
  `mpeg4`/`aac` encoder flags. The standard flavor still ships no FFmpeg.
- `lib/` and the touched tests were reformatted with the Dart 3.12 formatter.
- Added `flutter_tabler_icons ^1.43.0`.

### Fixed
- Explorer/list-view folder rows no longer render as unknown-file artwork after
  the rich-icon migration; they use `fileIconForEntry` again, with a regression
  widget test.

### Verified
- `flutter analyze`: clean except the pre-existing info-level doc-comment lint
  in `lib/shared/config/storage_config.dart`.
- `flutter test`: 279 pass, 2 skipped, 1 pre-existing unrelated failure
  (`nearby_share_screen_test` asserts a stale "Nearby Share" title).
- `flutter build apk --debug --flavor standard` and
  `--flavor universal`: both succeed. Standard APK contains no `libffmpeg` /
  Chaquopy traces; universal APK contains `lib/arm64-v8a/libffmpeg.so` and
  `lib/x86_64/libffmpeg.so` and declares `extractNativeLibs=true`.
- **Device verification completed later:** the merger UI and Android merge flow
  were tested on-device in 2026-11-29. The FFmpeg re-encode fallback itself was
  previously verified on the x86_64 Android 14 emulator (2026-11-10, see
  `PROVENANCE.md`).

## 2026-11-09 (WebDAV)

### Added
- **WebDAV client** (`features/ftp/`): WebDAV and WebDAVS are now first-class
  remote connection types. `WebDavRemoteService` performs authenticated
  PROPFIND listing (directories, sizes, modified times) and GET downloads over
  HTTP/HTTPS, with optional acceptance of invalid certificates for self-signed
  servers. Existing FTP screens, browser, store, and connection form handle the
  new protocols without a separate feature, and passive mode is hidden for
  WebDAV. A loopback PROPFIND/GET test covers listing and download.

### Changed
- `pubspec.yaml`: added `http: ^1.6.0`.
- Remote connections screen and core-features copy now describe FTP, SFTP,
  FTPS, and WebDAV together.

## 2026-11-09

### Added
- **Range selection** (`lib/features/explorer/`): select-to-item, select
  first/last, and shift-click extend primary selections across list and grid.
  The controller tracks an anchor, replaces the selection for a plain
  select-to, and unions ranges for first/last; search results and the folder
  picker use the same helpers.
- **Drag-and-drop** (`widgets/explorer_drag_and_drop.dart`): file tiles become
  draggable in selection mode with folder and breadcrumb drop targets. Drops
  queue copy/move operations through `TransferController` (Ctrl at drop copies,
  otherwise moves) instead of mutating files directly.
- **Home-screen shortcuts** (`data/platform/shortcut_platform.dart`,
  native `ShortcutManager` channel): pin a file or folder from the action sheet
  or a single-selection tile. Supports API 26+, reports
  pinned/already-pinned/unsupported/failed, and opens the pinned entry through
  the incoming-intent path.
- **Set folder as Home** (`SettingKey.homeFolder`): Explorer menu toggles the
  current folder as the persisted startup folder, with a settings row to clear
  it. `main.dart` seeds the start path from the setting.
- **7z extraction** (`koni_archive`, extract-only): `.7z` is recognized as an
  archive for extraction and password prompts; browsing and creation are
  rejected with clear messages. `.7z` was removed from incoming-intent archive
  routing because it is not browsable. RAR was intentionally skipped for
  licensing reasons.
- **PDF viewer** (`features/documents/`): native `PdfRenderer` channel
  (`getPageCount`, `renderPage`, `close`) renders pages to PNG off the UI
  thread; the Flutter screen paginates with prev/next, pinch-zoom, device-pixel
  scaling, and retry/error states. PDFs open from Explorer and "Open with";
  the manifest accepts `application/pdf`.
- **EPUB viewer** (`features/documents/`): in-app EPUB parser resolves
  `META-INF/container.xml` → OPF → manifest/spine, caps archive/chapter sizes,
  converts chapter XHTML into heading/paragraph/quote/code/list/image blocks,
  and derives chapter titles. A chapter reader provides a table of contents,
  selectable text, and previous/next navigation. EPUBs open from Explorer and
  "Open with"; the manifest accepts `application/epub+zip`.

### Changed
- Added `koni_archive ^0.9.0`, `html ^0.15.6`, and `xml ^6.5.0` dependencies.
- Archive password handling now covers ZIP and 7z through a shared
  "Archive password" dialog.

### Verified
- `dart format`: clean. `flutter analyze`: clean except the pre-existing
  info-level doc-comment lint in `lib/shared/config/storage_config.dart`.
- New document tests: 8/8 pass (PDF channel + format detection, EPUB spine
  order/metadata/chapter text, missing-container rejection); 7z extraction
  tests pass. The last full suite before the final viewer slices was 248 pass,
  2 skipped, 1 pre-existing unrelated failure (`nearby_share_screen_test`).
- **Untested on device:** no Android device was connected. Shortcut pinning,
  native PDF rendering, EPUB reading, drag-and-drop transfers, 7z extraction,
  range selection, and the home-folder startup path need manual verification.
  The full suite was not re-run after the final EPUB slice.

## 2026-11-02

### Added
- **Text/code editor** (`lib/features/media/`): the built-in text viewer now
  edits and saves in place. Edit mode swaps the read-only view for a monospace
  `TextField`, tracks unsaved changes ("Unsaved changes" in the app bar), and
  confirms discarding edits on stop/back (`PopScope`). Empty files get an
  **Edit file** button. An encoding menu (UTF-8, Latin-1, UTF-16 LE/BE) selects
  the decode/encode path in the new `text_file_encoding.dart`; BOMs are
  detected (UTF-8/UTF-16 LE/BE) and preserved on save, and non-BOM files fall
  back to UTF-8 when valid or Latin-1. Saves write bytes directly with
  `flush: true` and report failures without leaving the editor. Switching
  encoding while editing only changes the save target.
- **Batch rename** (`lib/features/explorer/`): multi-select rename now opens a
  batch dialog backed by `domain/batch_rename.dart` — find/replace, prefix,
  suffix, optional numbering (start/step/padding), and preserve-extension,
  with a live preview of changed names plus validation errors. Only changed
  items are queued as individual transfer-backed renames; a snackbar links to
  Transfers. Single-selection rename keeps the simple dialog.
- **File checksums** (`lib/features/explorer/domain/services/`,
  `widgets/file_checksum_sheet.dart`, adds `crypto`): file actions and the
  properties panel expose **Checksums** for MD5, SHA-1, SHA-256, and SHA-512.
  `FileChecksumService` streams the file in chunks into chunked digest
  conversions, so large files are never loaded whole; results can be copied.
- **Explicit hide/unhide** (`entry_actions_button.dart`): any file or folder
  can be hidden by adding a dot prefix through the transfer queue, and unhidden
  by removing it; the action knows whether the entry is already a dotfile.

### Changed
- **Storage permission prompt** (`explorer_controller.dart`,
  `window_manager.dart`): full storage access is now requested automatically on
  first launch (when no app window exists yet) if it can still be requested,
  instead of only showing the education card. Later window creation does not
  re-prompt, and a still-denied permission on resume now shows the blocked
  storage state. The permission card copy was updated to match the new flow.
- Tests: new `batch_rename_test`, `file_checksum_service_test`,
  `text_file_encoding_test`, and `text_file_viewer_screen_test`; explorer
  controller tests extended for the launch-permission behavior.

### Verified
- `flutter analyze`: no new issues (1 pre-existing info-level doc-comment lint);
  `flutter test`: 230 passed, 2 skipped, 1 pre-existing unrelated failure
  (`nearby_share_screen_test`). Standard debug APK built and installed on
  device (RMX3031) for manual verification of the editor, batch rename,
  checksums, hide/unhide, and first-launch permission prompt.

## 2026-09-06

### Fixed
- **Settings list froze after one scroll** (`lib/app/theme/glass.dart`):
  - **Root cause** — `GlowButton`'s container used
    `alignment: Alignment.center`, so as a `ListTile` trailing (Settings →
    History backup card's **Back up now**) it stretched to the full tile
    width, tripping `ListTile`'s full-width-trailing assertion. The layout
    throw fired when the card scrolled into view and left the sliver geometry
    dead — the list ignored further drags and taps until leaving/revisiting
    the route rebuilt it.
  - **Fix** — centering applies only when `expanded`; as a loose child the
    button now shrink-wraps to its label.
  - **Verified** — 3 new widget tests
    (`test/features/settings/settings_scroll_test.dart`: drag-down-reverse-up
    keeps scrolling, horizontal-drag ancestor variant, phone-width trailing
    size); `flutter analyze` clean; universal debug APK verified on device
    (RMX3031).

## 2026-09-05

### Added
- **History backup — reinstalls no longer wipe history** (transfer/download/QR
  histories, recents, favorites, and settings survive an uninstall):
  - **Design** (`lib/features/history_backup/`) — full snapshots of the app
    databases (`file_explorer.sqlite`, plus `downloader.sqlite` in the
    universal flavor) into the hidden public folder
    `<primary volume>/File Explorer/.history` (dot prefix keeps it out of
    sight; deleting its contents means "start fresh"). Export uses SQLite
    `VACUUM INTO` (consistent snapshot of a live DB, no close needed) plus a
    `history_meta.json` sidecar (schema versions, export time).
  - **Export triggers** — automatic on startup and on app-background
    (throttled, `WindowHost` lifecycle hook), plus a manual **Back up now**
    button with last-backup status in a new Settings → History backup card
    (`history_backup_controller.dart` + `HistoryBackupCard`).
  - **Restore** — automatic pre-startup import in `main()` (before any DB is
    opened) when local is missing/empty; plus a runtime **"Restore history?"**
    prompt (close + reopen) for the common case where storage permission —
    and therefore backup readability — is only granted after first launch.
    Never overwrites local history; skips snapshots from a newer schema
    (downgrade guard); "Not now" is remembered per snapshot.
  - **Bugs found by device testing** — `VACUUM INTO` refuses to overwrite, so
    only the first export ever worked (now stages to `.tmp` + rename, keeping
    the previous snapshot on failure); derived tables (36k search-index rows,
    eagerly-written settings defaults, auto-recorded recents) poisoned the
    empty/fresh guards, permanently blocking restores (guards now ignore
    them — snapshot content is still complete).
  - **Verified** — `flutter analyze` clean; 9 new backup unit tests pass
    (export-skip, snapshot+meta, restore, no-overwrite, schema guard,
    derived-only, dismissal); full suite 168 + 1 pre-existing unrelated
    failure (`nearby_share_screen_test`); uninstall/reinstall restore
    verified on device (RMX3031) with transfer + QR history intact.
- **Glassmorphism rework — neumorphism fully replaced** (`lib/app/theme/glass.dart`,
  `NeumorphicCard` deleted, 39 call sites across 14 files migrated):
  - **Foundation** — `GlassCard` (real `BackdropFilter` frosted panel),
    `GlassTile` (same language, no blur, for scrolling rows/grids),
    `GlassBlur` (frosted chrome: bottom nav), `GlassAmbientBackground`
    (accent-derived gradient blobs mounted once in `AppShell`; all scaffolds,
    app bars, and nav surfaces transparent), glass tokens in `AppTheme`
    (translucent sheets/dialogs/snackbars/cards/inputs/switches).
  - **3D thick-glass pass** — gradient edge-light rims (bright top-left),
    diagonal specular streaks, lit-top/shaded-base depth, accent outer glow
    on selected surfaces; refined to neutral smoke + hairline edges after
    device review (royal-blue tints read as dirt; blue kept for chrome only).
  - **Glow kit** (from reference screenshots) — `GlassIconChip` (kind-colored
    glowing leadings on rows, plain glyphs on grids), `GlowButton`
    (monochrome primary-gradient CTA: New window, Back up now, Restore,
    permission grant), glowing nav pill, luminous analyzer donut arcs.
  - **Verified** — `flutter analyze` clean; full suite 169 pass + 1 pre-existing
    unrelated failure; every screen screenshot-verified on
    device (RMX3031 + Pixel 6 emulator).
- **Standard flavor is now truly downloader-free** (`android/app/build.gradle`):
  per-flavor Chaquopy scoping still packaged the whole Python runtime, so the
  plugin is now skipped entirely for standard-only builds; release-binary
  inspection proves zero traces (no `download_task_rows`/yt-dlp/chaquopy
  strings in `libapp.so`, no Chaquopy classes in DEX, no Python assets/.so;
  universal still ships the full feature). Release discipline: always build
  flavors explicitly with `--dart-define=ENABLE_DOWNLOADER=false`.
- **History backup hardening** — statement-guard references to downloader
  types pinned the downloader graph in `standard` builds (found by the same
  string inspection); shared backup code now uses a backend registry with
  zero static downloader references (feature self-registers from its own
  provider initializer). Same release verification: zero traces.
- **Explorer app bar shows a static "Explorer" title** (was empty outside
  selection/picker modes).
- **Audio player shows a live spectrum graph instead of the static disc**
  (`lib/features/media/data/audio_visualizer.dart`,
  `presentation/widgets/audio_spectrum.dart`):
  - **Real FFT where the ROM allows it** — new `audio_visualizer` native
    channel (`Visualizer(0)` on the output mix, no permission/session needed)
    streams 32 log-spaced magnitudes at ~20 fps; capture runs only while
    audio plays (released on pause/track change/dispose).
  - **Honest fallback** — this Realme's ColorOS blocks output-mix attach
    (error -3, proven in logcat; Android exposes no API for another session),
    so when native capture fails the graph dances to a synthesized
    beat-synced signal through the same smoother/painter; static disc kept
    only where neither applies. Pause eases bars to a flat glowing baseline.
  - **Player screen glassed** — static "Audio Player" title, own ambient
    backdrop (route sits outside `AppShell`), readable filename/path tones;
    transport-row overflow fixed; control positions unchanged.
  - **Verified** — `flutter analyze` clean; 5 new smoother unit tests;
    screenshot-verified on device (RMX3031, light + dark).
- **Accent surfaces speak glass now** (`GlassMeterBar`, gradient nav pills,
  slider/button theme):
  - `GlassMeterBar` (gradient fill + glow + dual-mode track) replaces flat
    `LinearProgressIndicator`s: Home storage panel, analyzer category and
    folder bars — light-mode washout fixed.
  - Bottom nav / rail selected pill is a gradient-glow `_NavPill` (material
    indicator transparent); selected labels brightness-aware (white on dark,
    onSurface on light).
  - Theme `sliderTheme` (rounded track, white glowing thumb) and
    `filledButtonTheme` (primary + glow shadow) so sliders/buttons match.
  - **Verified** — screenshot-verified on device (RMX3031, light + dark).
- **Analyzer largest files are tappable** — jump to the containing folder in
  Explorer, like folder rows; grid tile extent 114 → 120 kills the 2px file-tile
  overflow.

## 2026-09-04

### Added
- **Directional slide animation for multi-window swaps** (switching windows no
  longer cuts instantly):
  - **State** (`lib/app/window/window_manager.dart`) — `WindowManagerState`
    gained `swapDirection` (`+1` = new window enters from the right,
    `-1` = from the left, `0` = no slide). Set on `select()` (new optional
    `direction` param), `addWindow()` (`+1`, `0` for the first window), and
    `removeAt()` (neighbor-aware; `0` when the same logical window stays
    active).
  - **UI** — `WindowHost` now wraps the active window in an `AnimatedSwitcher`
    (280 ms, `easeOutCubic`) with a Slide + Fade transition. Each animated
    child is a `KeyedSubtree` (keyed by window id) carrying its own
    `UncontrolledProviderScope` + `MaterialApp.router`, so the outgoing and
    incoming windows keep their own scopes/routers alive during the transition.
    The thumbnail `RepaintBoundary` stays outside the switcher, so there is a
    single `GlobalKey` and captures stay clean.
  - **Swipes** — edge swipes pass an explicit direction, so cyclic wraps
    (last → first via swipe left) still slide in from the correct side instead
    of flipping.
  - **Verified** — `flutter analyze` clean; `flutter test` 160/161 (the single
    failure in `nearby_share_screen_test.dart` is pre-existing on a clean tree);
    `app-standard-debug.apk` built, installed, and launched on device (RMX3031).

## 2026-08-30

### Added
- **Cookies support for the Universal Downloader** (unblocks Instagram and other
  login-walled sites):
  - **Root cause** — Instagram downloads failed with `Instagram sent an empty
    media response`. Instagram now blocks anonymous API requests that lack a
    browser fingerprint (yt-dlp issue #17074), and the downloader never passed a
    cookies file to yt-dlp, so every request was anonymous.
  - **Updating yt-dlp was not the fix** — the bundled `2026.8.19` was already the
    latest release on PyPI and already carried the Instagram extractor rework
    (#17075, #17126, #17278). The missing piece was cookies.
  - **Python** (`android/app/src/universal/python/downloader.py`) — new
    `_cookies_path()` / `_cookie_opts()` pass `cookiefile` to yt-dlp whenever an
    imported cookies file exists, applied in both `_base_opts` (downloads) and
    `resolve` (URL paste). `_friendly_error` now turns the raw Instagram text into
    an actionable "import a cookies file" message instead of the truncated
    `--cookies-f…`.
  - **Kotlin** (`src/universal/.../DownloaderBridge.kt`) — `import_cookies`,
    `clear_cookies`, and `has_cookies` MethodChannel handlers. Cookies live in
    app-private storage (`filesDir/cookies.txt`), the same directory Python's
    `_app_files_dir()` reads, matching how `ffmpeg` is already handled. Written
    via temp-file + rename so an in-flight download never reads a partial file.
  - **Dart** — `DownloadEngine` gained `hasCookies()` / `importCookies()` /
    `clearCookies()`, implemented in `ChaquopyDownloadEngine` (MethodChannel) and
    `FakeDownloadEngine`; `DownloaderState.hasCookies` plus `importCookies()` /
    `clearCookies()` on `DownloaderController`, seeded during `initialize()`.
  - **UI** — a "Cookies" row in the Downloader's **Download settings** card
    (Import / Clear). Import uses a new shared `FilePickerSheet`
    (`lib/shared/widgets/file_picker_sheet.dart`), modelled on the existing
    `FolderPickerSheet` and reusing `storageRepository`, so **no new
    dependency** was added.
  - **Verified** — `flutter analyze` clean; downloader controller tests 16/16;
    universal APK built and installed on device (RMX3031), and an Instagram
    download completed successfully with imported cookies.
  - **Caveat** — Instagram invalidates sessions aggressively (yt-dlp #17126 added
    detection for exactly this), so a stale `cookies.txt` must be re-exported and
    re-imported. Sites requiring request impersonation (`curl_cffi`, not bundled)
    still fail without cookies.

## 2026-08-28

### Fixed
- **Universal flavor failed to build** (Gradle 9.1.0 + Chaquopy 17.0.0):
  - **Root cause** — Gradle 9.1.0 broke Chaquopy 17.0.0's `onVariant` dependency
    injection (chaquopy issue #1441); the Python assets and `PyProject` task were
    never wired, so `assembleUniversalDebug` failed. 17.0.0 is the latest Chaquopy,
    so a version bump there was not possible.
  - **Fix** — bumped Gradle `9.1.0` → `9.2.1`
    (`android/gradle/wrapper/gradle-wrapper.properties`); AGP stays 9.0.1.
  - Pinned the build JDK to 17 (`org.gradle.java.home=/usr/lib/jvm/
    java-17-openjdk-amd64` in `gradle.properties`) because the system
    `java-21-openjdk-amd64` is a JRE without `javac`.
  - Added the Chaquopy Maven repo (`https://chaquo.com/maven`) to `settings.gradle`
    (pluginManagement) and `android/build.gradle` (allprojects).
  - Replaced the brittle `isUniversal` taskNames hack with a per-flavor Chaquopy
    config: `chaquopy { productFlavors { universal { version "3.12";
    extractPackages("yt_dlp_plugins"); pip { install "yt-dlp" } } } }`; the plugin
    is now applied unconditionally, and the `standard` flavor simply has no
    `productFlavors.universal` block, so it bundles no Python/yt-dlp.
  - **Verified** — `assembleUniversalDebug` BUILD SUCCESSFUL + installed on device;
    `assembleStandardDebug` BUILD SUCCESSFUL; both flavors share `applicationId` and
    install over each other.

### Fixed
- **"Open with" / share target now opens files in-app** (verified on device via
  ES File Explorer — image + video open in the built-in viewer):
  - GoRouter treated the launch `content://`/`file://` intent URI as a route
    (logged "no routes for location"). Added a top-level `appRouteRedirect`
    (`lib/app/router/app_router.dart`) that sends those schemes home; applied in
    `appRouterProvider` and `WindowHost.addWindow`.
  - Race condition — native flushed pending paths during `configureFlutterEngine`
    before the Dart handler registered, so shared files were lost. Native now
    exposes them via a `getPending` MethodCallHandler (`MainActivity.kt`); Dart
    pulls `getPending` in `initState` (`incoming_intent_handler.dart`).
  - `IncomingIntentHandler` wraps `MaterialApp.router`, so `GoRouter.of(context)`
    (ancestor search) returned null and `push` silently failed. It now receives
    `router: active.router` and uses `widget.router.routerDelegate.navigatorKey
    .currentContext` for the SnackBar.
  - ES File Explorer sends a `content://com.estrongs.files/...` URI that embeds the
    real path; `resolveContentPath` (`MainActivity.kt`) now falls back to that real
    path when MediaStore yields nothing.

## 2026-08-27

### Added
- **Two Android build flavors** for Google Play compliance:
  - `universal` — full app including the Universal Downloader (Chaquopy + yt-dlp + ffmpeg).
  - `standard` — Google Play build with the downloader fully excluded at every layer.
- Compile-time `enableDownloader` flag (`lib/shared/config/flavor_config.dart`,
  `const bool.fromEnvironment('ENABLE_DOWNLOADER', defaultValue: true)`) so the
  downloader graph is tree-shaken out of `standard`.
- Per-flavor `DownloaderBridge` Kotlin source sets (`src/universal` = real bridge,
  `src/standard` = no-op) invoked from `MainActivity.maybeSetupDownloaderBridge`.
- Gradle `flavorDimensions "store"` plus `universal`/`standard` product flavors;
  Chaquopy / Python / `ffmpeg` assets are applied only for `universal`.
  - `download_task_rows` Drift table extracted into a feature-local
   `DownloaderDatabase` (tree-shaken out of `standard`). See `docs/PLAY_STORE_FLAVORS.md`.

- **Save Current Wallpaper tool** (Home → Tools → Save Wallpaper):
  - Copies the device's current **home** and **lock** screen wallpapers into
    `File Explorer/Wallpaper` (creates the folder if needed).
  - **Quality preserved** — the real wallpaper files are copied **byte-for-byte**
    (original format, zero re-encode). When the OS blocks reading the file
    (common on OEM ROMs), the home screen falls back to the drawable encoded as a
    **lossless PNG**.
  - Shows a SnackBar with an **Open** action that navigates straight into the
    saved folder via the Explorer controller (the `explorer` route ignores
    `extra`, so the controller is opened first, then `context.go`).
  - New `lib/features/wallpaper/data/wallpaper_service.dart` (`saveCurrentWallpapers`
    + `SavedWallpaper`) and a `saveWallpaper` handler on the existing `wallpaper`
    MethodChannel in `MainActivity.kt` (`saveCurrentWallpapers` / `copyWallpaper`).
  - Present in **both** flavors — not downloader-gated.

### Changed
- Moved `android/app/src/main/{python,assets/ffmpeg}` → `android/app/src/universal/`
  so downloader-only assets no longer ship in `standard`.
- `app_database.dart` no longer owns the `DownloadTaskRows` table.
- Build commands:
  `flutter build apk --flavor universal --dart-define=ENABLE_DOWNLOADER=true` and
  `flutter build apk --flavor standard --dart-define=ENABLE_DOWNLOADER=false`.

### Fixed
- `MainActivity.openFileWithSystem`: `Intent(Intent.ACTION.VIEW)` (invalid dot) →
  `Intent.ACTION_VIEW` (correct underscore).
- `DownloaderController._startIfReady` now marks a task `running` and starts the
  engine synchronously, so `enqueue` reflects `running` immediately (pause/cancel
  work right after enqueue). Downloader controller tests are green.

### Fixed
- **Stale image thumbnails for directly-written files** (e.g. saved wallpapers):
  files written straight to disk were served a **stale/wrong MediaStore
  thumbnail** because the OS does not re-index an overwritten path, so
  `home_wallpaper.*` / `lock_wallpaper.*` in `File Explorer/Wallpaper` showed the
  same image. Native `getThumbnail` now **decodes the real image file**
  (`BitmapFactory` with `inSampleSize` downscaling) instead of
  `ContentResolver.loadThumbnail`, and the Dart disk-cache key now includes the
  file's **size + last-modified time** so an overwrite invalidates the cache.
  This also hardens thumbnails app-wide against MediaStore staleness.

## 2026-08-24

### Completed

- **Share feature (formerly "Nearby")** — device-to-device transfer on the same
  LAN (ShareIt/Xender style):
  - Picker-based selection: the Send tab opens Explorer in picker mode; chosen
    files/folders become outgoing items (folders expand recursively, preserving
    their relative path so the receiver rebuilds the tree).
  - UDP discovery now hits `255.255.255.255` plus every IPv4 subnet broadcast
    (`_broadcastTargets`), so peers on the same subnet are found reliably.
  - Renamed "Nearby" → "Share" across Home shortcut, Core Features, and the app
    bar.
  - Shared save location: each feature defaults to
    `<primary volume>/File Explorer/<Feature>`; Share receives into
    `/storage/emulated/0/File Explorer/Share` (configurable provider), matching
    the Downloader/QR convention.
  - Android 9 support via a dormant build flag
    `--dart-define=LEGACY_STORAGE=true` (uses `Permission.storage` + scoped
    paths); default build is unchanged.

- **Send-tab UX** (`nearby_share_screen.dart`):
  - File list scrolls in a middle `Expanded` (`SingleChildScrollView`) so even
    200+ files stay browsable; the scan button and a **collapsible "Nearby
    devices" accordion** are pinned at the bottom and always reachable. Tap the
    accordion header to minimize/expand; tap a discovered receiver to send.
  - Discovered peers persist after the scan window ends (shown while
    `state.peers.isNotEmpty`), rendered as `Card`s.

- **Connection-info dialog**: an info icon in the Share AppBar opens a compact
  dialog showing **device name, LAN IP, and port (45322)**. The IP is resolved
  from `NetworkInterface` (wlan preferred); no new dependency.

- **Real device name**: `NearbySharingState.selfName` was hardcoded to
  "My Phone". It is now resolved from Android `ro.product.device` via
  `dart:io` `Process.run('/system/bin/getprop', …)` (fallback to
  `ro.product.model` / `ro.build.product`), so each device shows its real model
  (e.g. RMX3031).

- **Multi-window**: removed the redundant floating bottom-right
  `WindowControlsOverlay` tray — the **Windows** nav destination already opens
  the switcher, which provides New/Close-window actions. `flutter analyze`
  clean; debug APK verified on device (RMX3031).

- **Bug fixes (verified cross-device: RMX3031 sender / CPH1859 Android 9
  receiver)**:
  - Blank Send tab — removed `Expanded` inside `SingleChildScrollView`.
  - Self-discovery loop — `startScan` listener ignores `peer.id == _deviceId`.
  - Pending files cleared only on a successful send — the listener clears
    `_pendingFiles` when the session finishes idle with no error; kept on
    failure.
  - Receiver keeps listening across transfers — incoming `NearbySessionFinished`
    no longer tears down hosting, only resets per-session transfer state.
  - Reconnect after manual stop — the 4-digit handshake code is generated once
    per app session and reused across `startHosting` calls, so a sender caching
    the old code can still reconnect.
  - Receiver UI cleanup — the 4-digit code card was replaced with a neutral
    "ready to receive" card (the code is still exchanged automatically); removed
    the unused `_peersCollapsedProvider`.

## 2026-08-23

### Completed

- **QR generator overhaul** (Generate tab, Home → Tools → QR scanner):
  - Customizable QR codes saved as PNG: **solid or gradient** colors (gradient
    direction: horizontal/vertical/diagonal), **transparent** background option,
    and **module styles** Square / Rounded / Dots (custom matrix renderer since
    `qr_flutter` only ships square/circle modules).
  - **Center logo** picker (gallery image, size slider) with a white backing for
    scannability; error correction auto-raises to High when a logo or Dots style
    is used. **Dots is now the default** module style.
  - **Download** writes the PNG into the public **Downloads/QRCodes** folder via a
    new Kotlin `saveQrToDownloads` MediaStore channel (API 29+ MediaStore, public
    Downloads on older versions) so generated codes are visible in the system
    Downloads app and gallery; the success SnackBar has an **Open** action.
    (Replaces the previous app-private, hard-to-find save path.)
  - **Collapsible color pickers** — the per-color selectors are compact chips
    that expand on tap to reveal fixed swatches plus a **custom HSV color dialog**
    (no new dependency); the panel collapses after a choice. Applied to
    Foreground, Background, and both Gradient colors.
  - New `qr_image_builder.dart` renders the QR matrix manually (gradient via a
    white-mask `dstIn` shader, rounded/dot modules, finder-eye drawing) and
    composes the logo + background color. `flutter analyze` clean; debug APK
    verified on device (RMX3031).

- **Storage Analyzer breakdown redesign** (`storage_analyzer_screen.dart`):
  - The donut chart is now centered on top and the category legend spans the full
    card width (previously the donut sat beside the legend and squeezed the
    labels into `…`).
  - Each category row now shows a thin colored **usage bar** under the label with
    right-aligned size + percent, so proportions are readable at a glance.
  - `flutter analyze` clean; debug APK verified on device.

- **Explorer navigation polish** (`explorer_screen.dart`):
  - Breadcrumbs now hide the synthetic, non-accessible root segments (`/`,
    `storage`, `emulated`) and start the trail at the real volume (`0` for
    internal, or the SD card label). Navigation paths still resolve correctly.
  - Removed the redundant AppBar **current-folder title** (it competed with the
    action icons and was unreadable); the breadcrumb already shows the location.
  - `flutter analyze` clean; debug APK verified on device.

- **Multi-window** (in-app window manager, reachable from the **Windows** nav
  destination / top-right overlay):
  - Each window is an independent navigation session with its own `GoRouter`
    (own back stack) and its own nested `ProviderContainer` (child of root)
    overriding per-window `explorerControllerProvider`,
    `explorerViewModeProvider`, and `fileSearchControllerProvider`, so folder,
    view mode, and search state are isolated between windows.
  - `WindowHost` renders the active window through a `MaterialApp.router`
    driven by that window's router, wrapped in a `RepaintBoundary` so its screen
    can be snapshotted.
  - The switcher is a **thumbnail grid** — live `RepaintBoundary` PNG captures
    stored per window — rendered as an overlay *outside* the boundary so the
    switcher UI itself is never captured. Tap a thumbnail to switch, `×` to
    close, and a FAB to open a new window at the current location. Styled with
    the app's neumorphic (`NeumorphicCard`) surfaces.
  - Settings/theme stay global; media-library local providers are shared.
  - `flutter analyze` clean; debug APK verified on device (RMX3031).

## 2026-08-22

### Completed

- Added a sixth theme accent, **Mint** (`#00B887`), to the Settings accent
  picker. The picker renders one swatch per `AppThemeAccent` value, and five
  swatches left an empty-looking sixth tile on the phone grid; Mint fills it.
  The color is the FDownloader brand green, requested to match a familiar look.
  Wired through the three switch sites: the `AppThemeAccent` enum
  (`app_settings.dart`), `appThemeSeed` (`app_theme.dart`), and the swatch
  label extension (`settings_screen.dart`). `flutter analyze` clean; debug APK
  verified on device (RMX3031).

- Media library folder tiles now render the kind-specific folder icon
  (`KindFolderIcon`) for **Documents** and **Archives**, matching the existing
  **Audio** treatment (gradient folder body + darker tab + glow). Previously
  Documents used a flat `insert_drive_file` icon and Archives fell through to
  the thumbnail path. Implemented as a `kind`-switched `kindIcon` in
  `_MediaFolderTile` (`media_library_screen.dart`): audio → `FileEntryColors.audio`,
  documents → `FileEntryColors.document`, archives → `FileEntryColors.archive`;
  images/videos/apps still use `MediaThumbnail`. `flutter analyze` clean; debug
  APK verified on device.

- **Hybrid thumbnail caching** for image and video thumbnails (media libraries,
  Explorer, and search), addressing the long-standing "thumbnail cache"
  roadmap item:
  - **Native-first** — a new Kotlin `thumbnail` MethodChannel
    (`com.ajayff4.fileexplorer/thumbnail`) resolves a file path to its
    MediaStore content URI and reads the OS thumbnail via
    `ContentResolver.loadThumbnail` (API 29+); on API 24–28 videos fall back to
    `MediaStore.Video.Thumbnails.getThumbnail`. This avoids a full decode for
    every MediaStore-indexed image/video.
  - **Persistent disk cache** — new `lib/features/media/data/thumbnail_cache.dart`
    stores thumbnail JPEGs under the app cache dir (`.../thumbnails`) with a
    simple LRU cap (300 files, oldest-deleted), replacing the previous
    `Directory.systemTemp` cache that the OS could wipe. In-memory map + in-flight
    dedup retained.
  - **Fallback** — images fall back to `Image.file` + `cacheWidth`; videos fall
    back to the bundled `video_thumbnail` FFmpeg decode (`decodedVideoThumbnail`),
    both sharing the same disk cache. Unindexed files (e.g. fresh downloads)
    still render correctly.
  - `media_thumbnail_io.dart` restructured: `mediaThumbnailFor` now returns
    `_ImageThumbnail` (native → `Image.file`) and `_VideoThumbnail` (native →
    decode) widgets. `flutter analyze` clean; debug APK built and installed on
    device.
  - Note: the new channel keeps the existing `@Suppress("DEPRECATION")`
    patterns (`DATA` column path→URI resolution, pre-Q `Video.Thumbnails`);
    safe for now — Android does not remove deprecated MediaStore APIs, and the
    pre-Q path is effectively dead code on current devices. See the migration
    options in `DOS_AND_DONTS.md` if a null-`DATA` edge case ever surfaces.

- Polished the **media folder grid** (`media_folder_screen.dart`) — it had
  been skipped by the earlier neumorphism pass and still used flat
  `surfaceContainerHighest` tiles with 2 px gaps and no rounding. Now rounded
  (radius 10) tiles, 8 px gaps, 12 px outer padding, and a slightly larger
  column divisor (`/96`) for breathing room. `flutter analyze` clean; debug APK
  verified on device.

- Redesigned the **list views** (Explorer and media library, both via the
  shared `FileEntryListTile`) from divider-separated rows into modern rounded
  cards:
  - No divider lines — cards separated by 8 px gaps, horizontal margin 12.
  - Extra row height (14 px vertical padding) and 56 px icon area.
  - Kind-colored tinted icon squircle (14 % alpha background + colored glyph)
    for folders/documents/archives/audio; real rounded thumbnails for
    images/videos/apps.
  - Bold filename, dimmed subtitle (size · date), and a wired-in
    `EntryActionsButton` (⋮ more menu) trailing — the widget existed but was
    previously unused. Hidden in selection mode.
  - `flutter analyze` clean; debug APK verified on device.

- Added a **Storage Analyzer** (`/analyzer`, reachable from Home → Tools →
  Analyzer):
  - Recursive background scan on an isolate (`Isolate.run`) that aggregates
    total size, per-category usage (image/video/audio/document/archive/app/other),
    per-folder subtree sizes, and the top files.
  - Manual recursive walk skips directories that cannot be listed — critical on
    Android 11+ where `Directory.listSync(recursive: true)` throws on protected
    `/Android/data` and aborts the whole scan (a first-pass bug that made the
    analyzer report 0).
  - UI: animated donut chart (rounded caps, segment gaps, center total) with a
    size + percent legend, a summary card that separates "your files" from the
    whole-volume `StatFs` figure (system + app data live outside shared
    storage), and top-10 largest folders (tap → Explorer) + top-20 largest files.
  - New `scan_probe_test.dart` covers the isolate scan/aggregation.
  - `flutter analyze` clean; debug APK verified on device (RMX3031).

- Added a **Recycle bin** (`/recycle-bin`, reachable from Home → Tools →
  Recycle). Deleted files are no longer erased outright — `TransferController`
  redirects `delete` to `moveToTrash`, so deletions are recoverable:
  - `RecycleBinRepository` (`lib/features/recycle_bin/data/`) moves a file or
    folder into a hidden `.recycle_bin` directory at the volume root and writes
    a `.meta.json` sidecar (original path, name, deleted-at, isFolder, size)
    so the entry can be restored or emptied later.
  - `TrashItem` entity + `RecycleBinController` (load/restore/deletePermanently/
    emptyTrash, plus `restoreMany`/`deleteMany` bulk variants), surfaced via
    `RecycleBinScreen` from Home → Tools.
  - Restore recreates the original parent directory and auto-renames on
    collision; delete-permanently and empty-trash erase the on-disk item(s).
  - Multi-select with **select-all**, bulk restore, and bulk delete (permanent
    delete shows a confirm dialog), plus a **list/grid view toggle** backed by
    reusable `TrashItemListTile` / `TrashItemGridTile` widgets
    (`lib/features/recycle_bin/presentation/widgets/`).
  - Repository tests in `test/features/recycle_bin/`; full suite green
    (135 tests). `flutter analyze` clean; debug APK verified on device.

- Fixed **transfer snackbars that never dismissed** and whose "Transfers"
  action was dead:
  - **Root cause** — Flutter 3.38+ changed `SnackBar` defaulting: a snackbar
    with an `action` now sets `persist: true` (no auto-dismiss) unless
    `persist` is explicitly `false`. Every transfer "queued" snackbar carries a
    "Transfers" action, so it stayed on screen indefinitely.
  - **Fix** — `persist: false` + explicit `Duration(seconds: 4)` on the three
    queued-snackbar sites (explorer multi-select, entry actions, media viewer).
  - Also captured `GoRouter.of(context)` up front and used `router.go(...)` for
    the action instead of the widget's own `context`, which was disposed after
    selection exit and made the button a no-op.
  - `flutter analyze` clean; verified on device — snackbar auto-dismisses after
    4s and the Transfers button navigates.

- Added **file encryption** (`.ff4`, the `.eslock`-style feature):
  - `EncryptionService` (`lib/features/encryption/data/`) implements AES-256-GCM
    with PBKDF2-HMAC-SHA256 (100k iterations) key derivation. A `.ff4` container
    holds magic/version, a salt, the GCM nonce, ciphertext, and tag. The original
    file name is stored in the header unless "encrypt file name" is checked, in
    which case it is length-prefixed inside the encrypted payload — either way
    the name + type are recovered on decrypt. Wrong passwords throw
    `WrongPasswordException`.
  - `EncryptionRepository` encrypts files/folders/multi-selects **in place**
    (each file becomes `<name>.ff4` or a 32-char random-hex id, original deleted,
    folder structure preserved) and decrypts `.ff4` containers back to their
    original names. Recursive `.ff4` discovery runs on an isolate
    (`scanEncryptedFiles`).
  - UI: encrypt dialog (password, confirm, show-password, encrypt-file-name) and
    decrypt dialog (password, show-password); long-press Encrypt/Decrypt on
    files and folders, multi-select Encrypt/Decrypt, tapping a `.ff4` opens
    decrypt, and a lock icon + `encrypted` color for `.ff4` files in list/grid.
  - **Encryptor** Tools screen (`/encryptor`): lists every `.ff4` file on the
    primary volume in one flat list, with list/grid toggle, multi-select, and
    select-all for bulk decrypt.
  - Encrypt/decrypt run through the **Transfer Station** as queueable
    `TransferOperation.encrypt`/`decrypt` tasks (progress, retry, cancel) instead
    of a blocking modal. Password is kept in-memory only (not persisted), matching
    the archive-password behavior.
  - Tests: `test/features/encryption/encryption_service_test.dart` (round-trips,
    wrong password, non-FF4 rejection, in-place folder encryption, name/id
    naming). Suite 142/142; `flutter analyze` clean; debug APK verified on device.

- **Consistency polish**:
  - List/grid view toggle is now a direct app-bar button (showing the target
    view's icon) in Explorer and Media libraries, matching Recycle bin and
    Encryptor.
  - Extracted `AppLoadingIndicator` (the analyzer's 64px `strokeWidth: 5`
    spinner) and replaced every full-screen `Center(child:
    CircularProgressIndicator())` with it; the analyzer's scanning view now uses
    the shared widget too.
  - Tools (Archiver/Downloader/Analyzer/Recycle/Encryptor) now navigate with
    `context.push`, so the Android back button returns Home instead of minimizing
    the app.
  - Destructive-action confirmation now also covers **multi-select delete** and
    **recycle-bin permanent delete** (previously only single-file delete honored
    the     "confirm destructive actions" setting).

- Added a **QR scanner** Tools feature (`/qr-scanner`, reachable from Home → Tools →
  QR scanner and the Core Features screen):
  - **Live camera scan** — `mobile_scanner` controller (QR-only formats,
    no-duplicate detection) with a scan-frame overlay, torch toggle, lifecycle
    pause/resume, and a permission-denied recovery view (opens app settings).
    Detected codes show a bottom sheet with copy / open-URL / scan-another.
  - **Generate** — `qr_flutter` renders a scannable QR from arbitrary text with a
    copy button.
  - **History** — Drift-persisted `qr_scan_rows` table (schema v11, guarded
    migration), surfaced as a History tab with per-item delete, clear-all, and
    tap-to-copy/open-link.
  - **Gallery scan** — `image_picker` picks a saved image and
    `MobileScannerController.analyzeImage` decodes any QR/barcode in it, reusing the
    same record + result-sheet path.
  - **Generation history** — generated QR codes are now recorded into the same
    history with a `type` column (`scanned`/`generated`); history tiles show a color
    badge distinguishing them. Added `QrScanType` enum + `type` column (schema bumped
    **v11 → v12**, guarded via `addColumnIfMissing`).
  - **Bug fix** — the Scan tab never started the camera: the `MobileScanner` widget
    (which requests camera permission) was only built once `hasCameraPermission` was
    already true, so on first open it fell into the "Camera could not be started"
    branch and never initialized. Now `MobileScanner` is always built and an error
    overlay is shown only when an actual error occurs. Lifecycle `start()`/`stop()`
    are guarded with `isRunning`.
  - `flutter analyze` clean; debug APK verified on device.

- Fixed the Home **Tools** row overflowing into 3 rows: replaced the single 6-wide
  `Row` of `Expanded` tiles with a 2×3 `Wrap` grid (tile width computed from
  `LayoutBuilder`), so every label (incl. "QR scanner") fits on one line.

## 2026-08-20

### Completed

- Fixed Home category/shortcut tiles not following the selected theme accent at
  launch — they stayed the default purple (`7C3AED`) until the user revisited
  the Home tab:
  - **Symptom** — pick any non-purple accent in Settings (e.g. green), relaunch,
    and the Home shortcut tiles (Images, Videos, Music, Files, etc.) render in
    the default purple; navigating away and back to Home "fixes" them. Other
    Home widgets (storage panel icons) and the rest of the app already themed
    correctly.
  - **Root cause (two compounding issues)** —
    1. MaterialApp's default `themeAnimationDuration` (200 ms) wraps the app in
       an `AnimatedTheme`. Settings load asynchronously, so when the accent
       arrives `FileExplorerApp` rebuilds and MaterialApp restarts the theme
       *animation*; `HomeScreen` rebuilds in the same frame the animation
       starts and reads the interpolated (still-purple) accent. The lazily
       built shortcut-grid items are never re-invoked as the animation
       progresses, so they stay purple.
    2. `_ShortcutGrid()` was instantiated `const`, so it was identical across
       `HomeScreen` rebuilds and its element never rebuilt to pick up the final
       theme.
  - **Fix** — set `themeAnimationDuration: Duration.zero` on `MaterialApp`
    (`lib/app/app.dart`) so a theme change applies instantly and any rebuild
    reads the final accent, and drop `const` from `_ShortcutGrid()`
    (`lib/features/home/presentation/home_screen.dart`) so the grid element
    rebuilds when `HomeScreen` does.
  - **Verification** — new regression widget test
    `test/theme_accent_repro_test.dart`: with a green accent + dark mode
    pre-saved, the shortcut-tile icon color must equal the app's resolved
    `darkTheme.colorScheme.primary` after settings settle (was purple before
    the fix). Full suite 131/131, `flutter analyze` clean; debug APK installed
    on the device (RMX3031) and confirmed to load the saved accent (red + light
    mode) correctly on first frame.

### Verified

- `flutter analyze` — clean.
- `flutter test` — **131/131 pass** (incl. the new theme-accent regression test).
- Debug APK on device (RMX3031 / Android 13): home tiles render the saved
  accent immediately at launch.

## 2026-08-20

### Completed

- CRED-style deep premium UI polish across the app (staged, uncommitted):
  - **Deep premium accent palette** — each theme accent now maps to a richer,
    more saturated seed color (`7C3AED` purple, `059669` green, `DB2777` pink,
    `DC2626` red, `2563EB` royal blue) for neon-glow gradients on dark surfaces.
  - **Neumorphic card system** — new `NeumorphicCard` widget
    (`lib/app/theme/neumorphic_card.dart`): soft extruded-plastic surface that
    matches the surrounding background hue, dual light/dark shadow pair
    (light top-left, dark bottom-right) derived from the base color, no
    gradients, large radius (default 24), and a tactile press feedback that
    swaps shadows inset on tap (110 ms).
  - **Card migration** — `Card` swapped for `NeumorphicCard` across Home
    (storage panel, shortcut grid, feature/downloader/transfer tiles, recents,
    favorites), Downloader (URL entry, settings, summary, task cards),
    Transfers (summary + task cards), Media (permission prompt, empty/error
    states), Search (hint/loading/empty/error), Settings (theme mode, accent
    picker, switch tiles), Core Features grid, and the storage permission card.
  - **Neumorphic control theming** — theme-wide updates in `app_theme.dart`:
    rounded (24 px top) bottom sheets with drag handle, filled rounded (16 px)
    input fields with primary focus border, switches with neumorphic thumb/
    track outline, rounded checkboxes (5 px) with white check mark, and
    segmented buttons with `primaryContainer` selection background.
  - **Home header** — `SliverAppBar.large` replaced with a pinned `SliverAppBar`
    for a denser, always-visible header.
  - **Kind-specific folder icons** — new `KindFolderIcon` widget
    (`file_entry_visuals.dart`): folder-shaped icon with a top-left→bottom-right
    gradient, darker tab, and soft glow; used for audio media folder tiles in
    list and grid views (with a new `leading` override on `FileEntryListTile`).
  - **Pending color unified** — Transfers and Downloader pending/summary stat
    color switched from orange (`FF9800`) to blue (`1E88E5`), consistent with
    the pending queue status color.
  - **Settings theme segment** — removed icons from the theme-mode segmented
    button and used compact visual density.

### Verified

- `flutter analyze` — clean (no issues).
- Committed as `55ed617 feat(ui): CRED-style neumorphic polish` (14 files,
  1 new: `neumorphic_card.dart`).

## 2026-08-20

### Completed

- Fixed the last stale widget test (`test/widget_test.dart`): the Home app bar
  no longer carries the "File Explorer" title (pinned `SliverAppBar`), so the
  dashboard assertion now checks for the `SliverAppBar` + storage/shortcut
  markers instead of the removed title. The full suite (130 tests) is green —
  no stale Home/media expectations remain.
- Downloader: **audio transcoding to MP3** via the bundled ffmpeg:
  - New `DownloadAudioFormat` enum (`original`/`mp3`); audio downloads pick an
    audio format, MP3 uses yt-dlp's `FFmpegExtractAudio` postprocessor
    (192 kbps) and the bundled LGPL ffmpeg.
  - `enqueue`/`start` engine path, MethodChannel, and Kotlin bridge thread the
    `audioFormat` through to `downloader.py`; the final filename is resolved
    from the converted `.mp3` (with a per-entry + prepared-name fallback).
  - URL entry card shows an **Audio format** chip row when Audio is selected.
- Downloader: **playlist/noplaylist handling refinement**:
  - New per-task **Playlist** toggle (FilterChip) in the URL entry card.
  - `start` passes `playlist` through to Python; `noplaylist` is now driven by
    the toggle (default off keeps single-video behavior), and the completed
    filename fallback scans playlist entries in reverse for the last file.
  - Task rows show a `Playlist` badge; audio MP3 tasks show an `MP3` badge.
- Persisted both choices on the task row — drift schema bumped to **v10** with
  `audioFormat` + `playlist` columns (defaults `0`/`false`), added via a guarded
  `pragma_table_info` check (reused the v9 `addColumn` helper) so fresh installs
  and version-skipping DBs upgrade cleanly. Restores/retries keep both.
- Fresh controller test: audio format + playlist flag carry through to the
  engine's `start` call.
- Fixed the **`user_version=7` migration crash** (2nd occurrence of the same bug
  class; the first was the v9 `duplicate column name: quality`):
  - **On-device symptom** — the Settings screen hangs with an endless
    `LinearProgressIndicator` at the top and every control dead. Root cause was
    not the settings screen itself: the whole app's drift DB open was failing.
  - **Root cause** — drift's `beforeOpen` runs `createAll` (`CREATE TABLE IF NOT
    EXISTS`) with the *current* schema before `onUpgrade`. A version-skipping DB
    (device was at `user_version=7`, predating the downloader) therefore already
    had every table materialized — including `download_task_rows` with the v10
    columns — before the migration branches ran. The `from < 8`
    `migrator.createTable(downloadTaskRows)` then threw `table download_task_rows
    already exists`, aborting the DB open. Every store-backed query
    (`SettingsStore`, `DownloadTaskStore`, `FavoritesStore`, `RecentsStore`,
    `TransferTaskStore`) then threw, so `SettingsController.loadSettings()`
    never finished and `isLoading` stayed `true` forever.
  - **Fix** — every `createTable` migration branch is now guarded with a
    `sqlite_master` existence check (`tableExists(...)` helper), mirroring the
    existing `addColumnIfMissing` pragma guard from the v9 fix:
    `if (from < N && !await tableExists('<table>')) { await migrator.createTable(...) }`.
  - **Why it was never caught by tests** — unit tests use fresh in-memory DBs
    that start at version 0 and never hit a skipped-version state. A
    version-skipping upgrade must be tested with a real pre-version DB file.
  - **3rd hit of the same class (during on-device verification)** —
    `duplicate column name: audio_format`: the new `addColumnIfMissing` guard
    compared the pragma result against a hand-written camelCase string
    (`'audioFormat'`), but drift's SQL column is snake_cased (`audio_format`),
    so the guard always missed and `addColumn` rethrew the duplicate-column
    error. Single-word columns (`quality`, `playlist`) were unaffected. Fixed by
    deriving the SQL name from the column (`column.name`) instead of a string
    literal. Documented in `DOS_AND_DONTS.md` / ROADMAP guardrails.
  - Documented as a permanent rule in `DOS_AND_DONTS.md` and the ROADMAP
    guardrails so it cannot happen a fourth time.

### Verified

- `flutter analyze` — clean.
- `flutter test` — **130/130 pass** (widget test included; no stale failures).
- **On-device upgrade check** (debug APK, RMX3031 / Android 13) — DB was
  `user_version=7` with `audio_format`/`playlist` already materialized;
  after launching the fixed build it opened cleanly (no
  `SqliteException` in logcat), `PRAGMA user_version` = **10**, and all v10
  columns present. Settings loading bar resolves instead of hanging.
- `python3 -m py_compile` on `downloader.py` — OK; the Python integration
  harness (`tool/downloader_integration_test.py`) still drives the public API
  unchanged (new `start` args are optional).

### Completed (Threads video downloads)

- Fixed **Threads downloads reporting "This link is not supported by yt-dlp"**
  even though the `yt-dlp-threads` plugin was installed:
  - **Symptom** — pasting a `threads.com`/`threads.net` link failed with
    `Unsupported URL`; yt-dlp fell back to its generic extractor. The error log
    showed the plugin was never loaded even though `yt_dlp_plugins/extractor/
    threads.py` was bundled in the APK's requirements.
  - **Root cause (two compounding issues)** —
    1. yt-dlp discovers plugins by scanning `sys.path` for a *physical*
       `yt_dlp_plugins/extractor` directory. Under Chaquopy, modules live in an
       in-APK virtual filesystem and are materialized only on import, so the
       directory is never visible to that scan.
    2. Worse, yt-dlp registers its own `PluginFinder` on `sys.meta_path` for
       `yt_dlp_plugins*`, and when the directory scan comes up empty it raises
       `ModuleNotFoundError` to prevent other importers from being tried — so a
       plain `import yt_dlp_plugins.extractor.threads` from app code was
       hijacked and failed too.
  - **Fix** —
    - Vendored the plugin under `android/app/src/main/python/yt_dlp_plugins`
      with `__init__.py` files (Chaquopy requires a regular package; the
      upstream pip package is a PEP 420 namespace package with no
      `__init__.py`), plus `extractPackages("yt_dlp_plugins")` so the files
      exist on disk.
    - `downloader.py` imports the plugin module **before** yt-dlp is imported
      (so yt-dlp's meta_path finder is never consulted), then registers
      `ThreadsIE` directly into `yt_dlp.extractor._extractors_context` after
      `gen_extractor_classes()` has populated the registry.
    - Registration is re-run after an in-app yt-dlp update reloads the
      interpreter's yt_dlp modules.
  - Documented in `DOS_AND_DONTS.md` + ROADMAP guardrails so plugin
    bundling/loading under Chaquopy is understood going forward.
- Kept the Copy URL kebab action on download task cards (all states), sharing a
  `_copyTaskUrl` helper.

### Verified

- `flutter analyze` — clean; `flutter test` — **130/130 pass**.
- Device (RMX3031 / Android 13): `downloader_debug.log` shows
  `ThreadsIE registered`; the previously failing URL
  `https://www.threads.com/share/BArqL89YDA/` now resolves with the bundled
  yt-dlp 2026.8.19 in the venv: title, `id`, 4 formats, 108s duration.

## 2026-08-19

### Completed

- Fixed the ffmpeg licensing issue — the bundled static ffmpeg binary was **GPLv3**
  (johnvansickle.com build with `--enable-gpl --enable-version3` + x264/x265/xvid),
  which imposes GPL obligations on a binary distributed inside a proprietary app.
  Replaced it with a **pure-LGPL 2.1** static build:
  - Cross-compiled FFmpeg 7.1 from the official release with Zig 0.13.0
    (`zig cc -target aarch64-linux-musl`) using `--disable-gpl --disable-nonfree`,
    only LGPL-compatible components enabled (h264/hevc/vp9/av1/mpeg4 decoders,
    common audio, mp4/matroska/webm muxers) — exactly what the downloader's
    merge/remux step needs (no re-encoding, no GPL codecs).
  - Binary is 14.9 MB stripped (was 51 MB) and fully static, so it still runs on
    Android (bionic) as a subprocess. Verified on-device: `ffmpeg -version` works
    and a real video+audio merge (`-c copy`) produced a valid MP4.
  - Shipped `LGPL-2.1.txt` + a `PROVENANCE` note next to the asset documenting
    source URL, build config, and the exact configure line; recorded in
    `docs/DOWNLOADER.md`.
  - APK size dropped from ~217 MB to ~196 MB.
- Added download quality presets (Auto / 480p / 720p / 1080p / Max):
  - New `DownloadQuality` enum (nullable) on `DownloadTaskRows` — drift schema
    bumped to **v9** with a `from < 9` migration adding the `quality` column.
  - Quality is chosen from chips on the downloader screen, persisted on the
    task row, forwarded through the MethodChannel to Python, and honored by
    `_format_for` (height-capped progressive format with a merged video+audio
    fallback).
- Bundled a static ffmpeg binary so merged video+audio streams work:
  - `assets/ffmpeg/ffmpeg` is copied into app-private storage on first launch
    (`extractFfmpeg` in `MainActivity.kt`) and located by `_ffmpeg_location`
    (test-harness env var → bundled binary → system PATH → imageio-ffmpeg).
  - Capped/max qualities can now fall back to `bestvideo[height<=H]+bestaudio`
    merging instead of single-progressive-only.
- Added a Python integration test matrix (`tool/downloader_integration_test.py`
  + `run_downloader_test.sh`): resolves and downloads a battery of public sites
  in a venv (with imageio-ffmpeg), covering the quality presets.
- Fixed downloads appearing permanently stuck at "Downloading":
  - **Root cause** — a corrupt pre-v9 drift database. `createTable`/`createAll`
    materialize the current table definition (which includes the `quality`
    column), so any DB reaching the `from < 9` migration step with that column
    already present (fresh installs, or a version-skipping DB) threw
    `SqliteException: duplicate column name: quality` during `beforeOpen`.
    The DB open failure then crashed `DownloaderController.initialize()` before
    it subscribed to the engine event stream, so Python actually completed the
    download but no event ever reached Dart — the task stayed frozen at
    "Downloading" with no progress/completion/failure.
  - **Migration fix** — the `from < 9` `addColumn(downloadTaskRows.quality)`
    step is now guarded by a `pragma_table_info` existence check
    (`app_database.dart`); it only adds the column when it is actually missing,
    so any pre-v9 DB upgrades cleanly.
  - **Controller hardening** — `DownloaderController.initialize()` now
    subscribes to `engine.events()` *first* and wraps both store loads in
    try/catch (`downloader_controller.dart`). A broken store can no longer
    prevent event delivery or the task lifecycle.
  - **Debug instrumentation** — `downloader.py` gained a `_debug()` helper that
    appends timestamped lines to `files/downloader_debug.log`; `MainActivity.kt`
    gained `Log.d("DownloaderDebug", ...)` lines for `start` calls, event
    subscription/cancel, and drained events. Both proved Python was completing
    downloads while the UI was not updating.
  - **Verification** — `flutter clean` + rebuild + full uninstall/reinstall on
    the real device (wiping the corrupt DB): no `SqliteException` in logcat,
    DB opens at `user_version=9`, and a live YouTube Short download completed
    end-to-end with the persisted task marked `completed` (status enum index 2).

### Verified

- `flutter analyze` — clean (both edited Dart files).
- Live end-to-end download on a real device (wireless debug) after the fix.
- Pulled device DB: `user_version=9`, `download_task_rows.quality` present,
  persisted task status = `completed`.
- `tool/run_downloader_test.sh` integration matrix — all sites in the battery
  resolve and download.

## 2026-08-14

### Completed

- Rounded out the Universal Downloader after the first live end-to-end download on a real device:
  - **Pause/resume** — a full-stack `paused` status: `pause`/`resume` on the engine seam, MethodChannel cases in `MainActivity.kt`, Python `_pause_events` (the progress hook blocks in place on the worker thread so the connection stays alive; resume sets the event and the download continues seamlessly, cancel wakes a blocked hook and aborts).
    - `DownloadTaskStatus.paused` was appended at the end of the enum so existing Drift rows (persisted by index) stay valid.
    - Cancel now also cancels paused tasks (previously a blocked thread would have kept running).
    - Interrupted `paused` tasks restore as failed, same as `running`.
    - UI: pause/resume icons on active tasks, a paused status color/icon, and paused shows progress.
  - **Copy-error button** — failed tasks expose a one-tap "copy error" action that puts the failure message on the clipboard.
  - **Browse as a separate view** — "Open folder"/"Browse" now push a dedicated `DownloadBrowseScreen` (`/downloader/browse`) instead of switching to the Explorer tab, so back returns to the downloader (not Explorer). The browse view lists folder contents, navigates up/down, and opens files through the existing preview pipeline.
  - **Grid view for browse + folder picker** — the downloader browse view and the change-folder picker now render entries as grids (thumbnails/icons, 4–8 responsive columns) via a shared `DownloadEntryGrid` widget, matching Explorer's grid instead of plain list rows.
  - **Kebab menu polish** — completed-task actions (Move to / Open folder / Browse) moved into a polished `PopupMenuButton` on the card's right side (rounded surface, soft icon tiles) instead of the in-card button row.
  - **Full path in folder picker** — the current-path text in the output-folder picker wraps to 2 lines instead of hard-truncating with `...`.
  - **Completion datetime** — finished tasks show when they completed via a new `formatDownloadTimestamp` helper (Today/Yesterday at HH:MM, or `DD Mon HH:MM`).
  - **Folder-create crash fix** — the new-folder dialog no longer uses a `TextEditingController` (disposing an in-use controller mid-teardown tripped a framework assert); it captures input directly instead.
- Documented downloader limitations in `docs/DOWNLOADER.md`: site support is limited to what `yt-dlp` can resolve (e.g. Threads and sites without a working extractor will not download), no playlist handling, no ffmpeg-based format conversion/merging, no DRM/logged-in content, and no resumed byte-range downloads after a network drop.
- Downloader controller tests grew from 10 to **15** (pause, resume, ignore-pause-on-failed, cancel-paused, restore-paused-as-failed).

### Verified

- `flutter analyze` — clean.
- Downloader controller tests — 15/15 pass.
- Live YouTube download confirmed end-to-end on a real device (wireless debug).

## 2026-08-13

### Completed

- Added a Universal Downloader: paste a YouTube/Instagram/Twitter/other media link and download it as video or audio with queueing, live progress/speed, retry, cancel, and a concurrent-download limit. Implementation reference: `docs/DOWNLOADER.md`.
  - **Engine** — yt-dlp is bundled into the APK through the Chaquopy Gradle plugin (CPython 3.12 + `pip install yt-dlp`). `download_engine.dart` defines the seam; `ChaquopyDownloadEngine` drives it over a MethodChannel/EventChannel, with a `FakeDownloadEngine` stand-in for non-Android dev and tests.
  - **Python module** — `android/app/src/main/python/downloader.py` wraps yt-dlp: `resolve`/`start`/`cancel`, single-file video/audio formats (no ffmpeg needed), progress hooks pushed into a drain queue.
  - **Kotlin bridge** — `MainActivity.kt` exposes `resolve`/`start`/`cancel` plus an EventChannel that polls the drain queue every 150 ms; values are `unbox()`ed from Chaquopy `PyObject`s into codec-safe types.
  - **Controller** — `DownloaderController` handles enqueue, concurrency gating (`maxConcurrentDownloads`, 1–16), progress/status event application, cancel, retry, clear-finished, and restoring interrupted running tasks as failed. Settings (concurrency + output folder) persist via drift.
  - **Persistence** — new `DownloadTaskRows` drift table (schema v8 + migration); task rows saved on every change so history survives restarts.
  - **UI** — `DownloaderScreen`: URL entry with paste-from-clipboard and video/audio chips, active/finished queues with progress bars and speed, a summary card (pending/done/failed), settings card with concurrency stepper and a folder picker, and per-task cancel/retry/move-to/open-browse actions.
  - **Navigation** — new `/downloader` route plus Home tile, More-sheet entry, and Core Features card.
  - **Gradle** — Chaquopy v17.0.0, 64-bit ABIs only (`disable-abi-filtering=true` so Flutter doesn't re-add `armeabi-v7a`, which Chaquopy doesn't ship for Python 3.12+), `minSdk` raised to 24.
  - **Tests** — 10 fresh `DownloaderController` tests: enqueue→running→completed, failure + clear-finished, retry, cancel, concurrency cap and next-start-on-finish, persistence restore, interrupted→failed, and settings save/load.
  - Verification: `flutter analyze` clean, `flutter test` all green, `flutter build apk --debug` succeeds with yt-dlp bundled. Live end-to-end download on a real device is still pending.

## 2026-08-09

### Completed

- Added background search index pre-warm and post-invalidation re-warm so indexed folder searches stay fast:
  - `FileSearchController.warmUpIndex(root)` pre-builds/persists a root's index (walks the tree once, seeds MediaStore rows); it is a no-op when the index exists, when a build is already in flight, or when indexed search is disabled.
  - `searchIndexPreWarmProvider` (watched from `app.dart`) warms every storage volume root once browse permission is confirmed, so the first folder search never forces an on-demand walk.
  - `searchIndexInvalidationProvider` now re-warms the roots it clears after a completed transfer instead of leaving them missing: `SearchIndexStore.clearIndexesForPaths` reports the cleared root paths and each root is rebuilt in the background.
  - Fresh tests: `warmUpIndex` pre-builds and is gated on indexed search, completed transfers clear then re-warm overlapping roots, and volume roots pre-warm only once permission is granted.

- Added in-app ZIP archive browsing:
  - Opening a `.zip` file shows its contents directly in a folder-style viewer (`ZipViewerScreen`) instead of only offering "Extract here".
  - Folder navigation, back-to-parent, and refresh inside the archive.
  - Archive entries render with folder/file type badges and human-readable sizes.
  - "Open with" opens the whole archive via Android's system app chooser.
- Added in-app preview for files inside ZIP archives:
  - Images, videos, audio, text/code files, and "Open as" for forcing a type.
  - ZIP media previews now reuse the **same** full-featured viewer/player used for regular files (`MediaViewerScreen`):
    - Images: pinch/double-tap zoom, rotate, swipe next/previous, share, details, delete, transfer-backed rename, and set-as-wallpaper.
    - Video: auto-hiding controls, landscape mode, 10-second double-tap seeking with ripple, playback speed, loop, shuffle, previous/next, mute, and screen-wake wakelock.
    - Audio: seek, speed, volume, mute, loop, shuffle, previous/next, and details.
  - Entries are extracted to a temporary file for playback and cleaned up when the preview closes.
- Replaced the separate, reduced-feature ZIP image/video/audio screens with the shared viewers/players (single implementation, no duplicated media UI).

## 2026-08-08

### Completed

- Expanded the MediaStore API from images/video/audio to **every** library kind — documents, apps, and archives are now answered from Android's MediaStore `Files` collection:
  - Native `queryMedia` gained extension filtering (`extensionFilterFor`) so `document`/`archive`/`app` kinds are served from `MediaStore.Files` instead of the recursive walker; the walker remains the fallback for non-Android platforms and query failures.
  - `MediaStoreMediaLibraryRepository` now answers all kinds (image, video, audio, document, archive, app) from the index, matching the app's `FileSystemEntryType` mapping.
  - New native `queryFiles` MethodChannel: per-folder MediaStore listing, used by the media folder view for a fast path instead of walking the directory tree.
  - New native `countMedia` MethodChannel: per-folder type counts from MediaStore, used by Explorer's type-filter folder listings (with filesystem walker fallback).
  - New native `scanFiles` MethodChannel wrapping `MediaScannerConnection.scanFile`.
- Added post-transfer MediaStore rescanning (`mediaStoreScanProvider`, watched from `app.dart`):
  - When a transfer completes, its source and destination paths are sent to the OS media scanner so newly created files (copy/move/rename/extract/compress destinations) appear in MediaStore-backed views immediately and moved/deleted source rows are pruned.
  - Best-effort scanning; failures never surface as unhandled errors.
  - Fresh tests for completed-transfer scanning and the non-Android no-op path.
- Cleaned up `StorageRepository`: removed `folderContainsFileType` (no production callers) and its recursive walker, keeping the interface minimal.
- Fixed "Open with"/share for files outside the FileProvider root (e.g. `Directory.systemTemp`), and returned readable error messages when no app can open a file.
- Device permission and routing fixes on the real Android device (permission recovery guidance, media library screen permission handling, routing docs added in `docs/ROUTING.md`).

## 2026-08-06

### Completed

- Added built-in text file viewer:
  - Opens `.txt`, `.md`, `.html`, `.css`, `.js`, `.ts`, `.jsx`, `.tsx`, `.json`, `.xml`, `.yaml`, `.py`, `.java`, `.kt`, `.dart`, `.go`, `.rs`, `.c`, `.cpp`, `.php`, `.rb`, `.swift`, and many more text-based file types.
  - Monospace font display with selectable text.
  - Toggle line wrapping on/off.
  - Adjustable font size (10pt to 24pt).
  - Loading state, error handling with retry, and empty file state.
  - Text files now open in built-in viewer by default instead of system app chooser.
- Updated "Open as" Text option to show choice between built-in text viewer and system apps.
- Added "Open with" for non-previewable files:
  - Tapping any file (PDF, documents, etc.) in explorer now opens Android's app chooser instead of doing nothing.
  - Grid and list views both handle taps for all file types.
  - Uses existing `openLocalFileWithSystem` MethodChannel with MIME type lookup.
- Added "Open as" action for forcing file type:
  - Long-press any file and tap "Open as" from the actions sheet.
  - Shows type options: Text, Image, Video, Audio.
  - For Image/Video/Audio: shows a choice between "Use File Explorer" (built-in viewer) and "Use other app" (system chooser).
  - For Text: directly opens system chooser with `text/plain` MIME type.
  - Selection bottom bar "More" delegates to full actions sheet when single file is selected.
- Enabled Android predictive back gesture (`android:enableOnBackInvokedCallback="true"` in manifest).
- Added list view to media library screens:
  - All media libraries (Images, Videos, Audio, Documents, Apps, Archives) now support grid and list view toggle.
  - List view shows 64x64 thumbnails with badge count, name, total size, and relative date.
  - All media libraries now use 3-column grid consistently (was 4-column for non-image/video).
- Replaced sort icon with `...` more menu in media libraries:
  - Menu matches explorer pattern with view toggle (grid/list) and sort options with check marks.
  - Sort options: Name A-Z/Z-A, Modified newest/oldest, Size largest/smallest, Type A-Z.
- Documents folder view now uses blue file icon (`insert_drive_file`) instead of extension badges.
- Document file names now show in media folder view (same as audio/app/archive).
- Extracted shared `FileEntryListTile` widget for consistent list rendering across explorer and media:
  - 64x64 thumbnail with icon fallback, badge count, name, subtitle (size/date or count/date).
  - Selection mode support with checkbox.
  - Used in both explorer list view and media library list view.
- Added shared number formatting utilities (`lib/shared/formatters/number_format.dart`):
  - `formatCount` adds comma separators (e.g. 1,606).
  - `formatItemCount` formats item counts with commas.
  - Used consistently across explorer, media library, and properties panel.
- Added shared `formatRelativeDate` helper for relative time display (e.g. "3d ago").
- Properties panel now supports multi-select:
  - Accepts list of entries instead of single entry.
  - Multi-select shows: Path (common parent), Contains (X files, Y folders), Size, Bytes.
  - Single select shows: icon, name, type, path, MIME type (files), contents (folders), size, bytes, modified.
  - Folder size computed asynchronously with "Computing..." state.
  - Copy path button (copies common parent for multi-select).
  - Location section removed (was redundant).
- Explorer list view updated to use shared `FileEntryListTile`:
  - Shows badge count for folders, size + date for files, count + date for folders.
  - Selection count in app bar uses comma formatting.
- Added Android MediaStore-backed media category discovery:
  - New native `queryMedia` MethodChannel (`com.ajayff4.fileexplorer/media_store`) querying MediaStore Images/Audio/Video off the main thread.
  - New `MediaStorePlatform` Dart wrapper and `MediaStoreMediaLibraryRepository` implementing `MediaLibraryRepository`.
  - Images/Videos/Audio category views now load from Android's OS-maintained media index instead of recursively walking the filesystem; category open time dropped from scan-dependent (grew with folder/file count) to ~1–2s, matching ES File Explorer.
  - Results filtered to the requested storage root and hidden dot-path segments skipped, matching previous walker behavior.
  - Automatic fallback to the recursive walker for non-media types (documents, apps, archives), on non-Android platforms, and on MediaStore query failure.
  - Added unit tests for channel row mapping, root filtering, fallback, and non-media delegation.
- Added Phase 2 MediaStore expansion (walk cache + Search integration):
  - New `MediaLibraryWalkCache`: one single-pass recursive walk per storage root, bucketed by entry type, with 5-minute TTL and in-flight dedup so concurrent category opens share one walk. `StorageMediaLibraryRepository` (documents/apps/archives fallback) now serves results from it.
  - Shared MediaStore→`SearchResult` mapping helpers (`media_store_search_results.dart`) reused by category discovery and Search.
  - Search type-only browse (filter chips, no query): media types answered from MediaStore in milliseconds and merged with walker results for non-media types; per-type walker fallback when a MediaStore query fails.
  - Search index build/reindex: seeded from MediaStore media rows (deduped by path) so media files are indexed even when the walk hits its entry cap; the walk skips already-seeded paths.
  - Search walks now propagate entry depth so shallower matches sort before deeper ones, matching the existing comparator's intent.
  - New unit tests: walk cache (single walk, TTL expiry, in-flight dedup, invalidate) and Search MediaStore paths (merge, root filtering, fallback, index seeding, no duplicates).

### Verified

- `flutter analyze`
- `dart format lib test`
- `flutter test` (3 pre-existing stale widget expectations around Home/media behavior remain)
- `flutter build apk --debug`
- Real-device pass: Images/Videos/Audio categories open in ~1–2s via MediaStore.

### Pending Verification

- Real-device pass for media library list view toggle and sort menu.
- Properties panel multi-select with large folder counts.

## 2026-08-05

### Completed

- Added media folder view with folder-based browsing:
  - Media libraries (Images, Videos, Audio, Documents, Apps) now expose a folder view that groups files by their parent folders.
  - Folder view shows file counts per folder and uses a three-column grid for images/videos, four-column for other types.
  - Long-press in media folder view opens a bottom sheet with `Open in folder` to navigate to the full Explorer with the matching type filter pre-applied.
  - Folder view names are now specific to each media kind (Audio, Apps, Archives, etc.).
  - Hidden folders are filtered out of the image folder view.
  - Folder view is linked to the actual Explorer so tapping a folder opens it in full Explorer context.
- Expanded the video player:
  - Added a mute/unmute button to playback controls.
  - Added double-tap to seek: double-tap left half to rewind 10s, right half to forward 10s, with a ripple animation at the tap position.
  - Added a native Android wakelock MethodChannel so the screen stays awake during video playback and releases when paused or disposed.
  - Fixed orientation handling so media viewer locks to portrait by default and allows all orientations only during fullscreen/landscape playback.
- Removed depth limitations:
  - Storage repository, media library scanning, and search no longer cap directory traversal at 5 levels.
  - All nested folders are now traversed for counts, media results, and search indexing.
- Cleaned up Explorer regular view by removing redundant item counts from list/grid tiles.
- Fixed media folder screen navigation bugs and search mode code refactoring.

### Verified

- `flutter analyze`
- `dart format lib test`

### Pending Verification

- Real-device pass for video double-tap seek, mute, and wakelock behavior.
- Media folder view long-press navigation to Explorer on a real device.

## 2026-08-02

### Completed

- Expanded archive workflows (full ZIP/TAR/GZ/TAR.GZ support):
  - `.zip` files expose `Extract here` from file actions.
  - Compression opens an options dialog with file name, type (ZIP/TAR/GZ/TAR.GZ), compression level, and password fields.
  - Files, folders, and selected entries can be compressed with ZIP or TAR.
  - ZIP compression supports optional passwords; other formats show ZIP-only password guidance.
  - Single files can be compressed with `Compress to GZ`.
  - Folders can be compressed with `Compress to TAR.GZ`.
  - Archive extraction supports `.zip`, `.tar`, `.gz`, `.tar.gz`, and `.tgz`.
  - Archive operations run through Transfers with progress, retry, cancel, and conflict policy handling.
  - Added the `archive` package as a direct dependency with transfer executor tests.
- Added "New folder" and "New file" actions to Explorer:
  - App-bar/dropdown actions create a folder (`createFolder`) or an empty text file (`createFile`) in the current directory with inline dialogs and confirmation feedback.
- Polished grid-first browsing across the app:
  - Explorer, Search, and Media libraries now default to grid view for denser folder/file browsing.
  - Selecting the Files tab resets Explorer to grid view.
  - Grid tiles keep icons, long names, and item counts aligned in fixed slots.
- Refactored search mode presentation:
  - Extracted shared file entry visuals for reuse across Explorer and Search.
  - Reduced duplication between search and explorer screen layouts.
- Added selection bottom bar for Explorer multi-select:
  - Multi-select now shows a bottom action bar with copy, move, and delete batch operations.
  - Selection state and actions are shared between list and grid views.
- Added media folder view foundation:
  - Media libraries now support a folder-based view that groups results by parent directory with file counts.
  - Folder view uses three-column grid for images/videos and four-column for other types.

### Verified

- `flutter analyze`
- `flutter test test/features/transfers/data/local_transfer_executor_io_test.dart`
- `flutter build apk --debug`

### Pending Verification

- Real-device pass for archive compress/extract with passwords.
- Grid-first layout across Explorer, Search, and Media on various screen sizes.

## 2026-08-01

### Completed

- Added in-app media preview from Explorer:
  - Image, video, and audio files now open inside the app instead of doing nothing.
  - Media previews receive same-type sibling files so previous/next and shuffle can work within the current folder.
- Built a fuller video player:
  - Added start/end, previous/next, 10-second seek, play/pause, looping, shuffle, playback speed, landscape mode, background playback option, and auto-hiding controls.
  - Fixed rotated-video aspect handling by honoring `rotationCorrection` when calculating display ratio.
  - Moved video preview outside the app shell so bottom navigation does not appear during playback.
- Expanded the image viewer:
  - Added pinch zoom, double-tap zoom, swipe previous/next, rotate, labeled bottom controls, Android share, and a More menu.
  - More menu now contains Info, Delete, Rename, and Set as wallpaper.
  - Delete queues through Transfers after confirmation.
  - Rename now queues through Transfers and validates path separators.
  - Share now opens Android's system share sheet through a content URI.
  - Set as wallpaper is wired through an Android `WallpaperManager` MethodChannel.
  - Fixed image More-menu route timing around rename/delete/info actions so dialogs and sheets are opened after the popup menu settles.
  - Moved the image rename dialog text controller into the dialog lifecycle and delayed transfer queueing until after the dialog transition settles.
  - Tightened image toolbar and More-menu density by reducing button slots, row height, and icon/title gaps.
- Expanded the audio player:
  - Added a dedicated audio player surface with title/path, volume slider, mute/unmute, previous/next, loop, shuffle, speed, seek, and info.
- Added Android open-with support for unsupported files:
  - Unknown previews now show `Open with`.
  - Android launches the system chooser with a `FileProvider` content URI.
- Updated Search result behavior:
  - File result taps now open the file preview instead of jumping to the containing folder.
  - Search result rows now expose a visible `Open folder` text action that preserves the previous containing-folder navigation behavior.
  - Search results now use shared media thumbnails for images, videos, and apps, with icon fallback for other file types.
  - Search results now render as grid tiles by default.
- Expanded Explorer long-press actions:
  - Long-press now opens the entry actions sheet instead of immediately toggling selection.
  - The actions sheet keeps `Select` available for selection mode.
  - File actions now include `Share` and `Open with` using the shared Android media action channel.
- Added first archive workflow:
  - `.zip` files now expose `Extract here` from file actions.
  - ZIP extraction asks for an optional password from file actions.
  - Missing or wrong ZIP passwords now show a readable transfer failure instead of a decoder null-check error.
  - Compression now opens an options dialog with file name, type, compression level, and password fields.
  - Supported compression types are ZIP, TAR, GZ, and TAR.GZ.
  - Files, folders, and selected entries can be compressed with ZIP or TAR.
  - ZIP compression can use the optional password field; other formats show ZIP-only password guidance.
  - Single files can be compressed with `Compress to GZ`.
  - Folders can be compressed with `Compress to TAR.GZ`.
  - Archive extraction now supports `.zip`, `.tar`, `.gz`, `.tar.gz`, and `.tgz`.
  - Archive extraction writes directly into the selected/current folder instead of creating an extra wrapper folder.
  - Archive extract/compress operations run through Transfers with progress, retry, cancel, and conflict policy handling.
  - Archive, rename, and confirmed delete dialogs now queue through a live transfer controller after the actions sheet closes.
  - Added `archive` as a direct dependency and covered archive extract/compress behavior with transfer executor tests.
- Polished file details:
  - Replaced the redundant Parent folder row with a `MIME Type` row.
  - Added the `mime` package as a direct dependency.
- Added a Home feature listing page:
  - Home has a `What this app can do` entry.
  - The feature page has a back action and a richer card grid for the app's core capabilities.
  - Tightened feature-card spacing and centered the leading icon vertically.
- Polished grid browsing:
  - Explorer now opens in grid view by default.
  - Selecting the Files tab resets Explorer to grid view.
  - Explorer and media grid tiles keep icons, long names, and item counts aligned in fixed slots.
- Documented Android wireless debugging in `README.md`.

### Verified

- `flutter analyze`
- `flutter test test/features/transfers/data/local_transfer_executor_io_test.dart`
- `flutter build apk --debug` after native media action changes

### Verification Note

- APK builds are only necessary after native Android/iOS, Gradle, manifest, platform-channel, dependency, or asset changes. Dart-only layout/timing fixes can usually stop at `dart format` and `flutter analyze` unless runtime behavior needs a packaged APK.

### Pending Verification

- Real-device pass for image wallpaper setting, media controls, and viewer gestures.
- Existing widget tests need updating for the current Home/media library behavior.

## 2026-07-30

### Completed

- Documented current roadmap gaps and aligned the immediate task list with the actual app state.
- Restored local verification after the type-filter browsing changes:
  - Formatted `lib` and `test`.
  - Fixed the Explorer breadcrumb analyzer lint.
  - Updated search test repositories to implement `folderContainsFileType()`.
- Hardened type-filter browsing coverage:
  - Added widget coverage for Home category shortcuts opening Explorer with an active type filter.
  - Added controller coverage for type-only search returning matching descendants without a text query.
  - Made fake storage folder type checks reflect sample folders instead of always returning true.
  - Streamed recursive folder scans so type checks can stop on the first match without materializing full directory listings.
  - Fixed filtered folder counts so folder tiles show matching files for the active type instead of total child entries.
- Polished file properties:
  - Added storage label, storage root, parent folder, full path, formatted size, raw byte count, modified date, and item count rows.
  - Added widget coverage for storage/location property rows.
- Added first media library slice:
  - Added `/media/:kind` routes for images, videos, audio, documents, and apps.
  - Added Home media library entry points while keeping Explorer folder-filter shortcuts intact.
  - Added flat media library screens with result count, storage scope, refresh, and browse-folders action.
  - Media result taps open the parent folder in Explorer with the matching type filter preserved.
  - Fake storage now returns path-specific sample folders and files for media library testing.
  - Added widget coverage for opening the Images media library from Home.
- Added first thumbnail slice:
  - Image and video media rows now render local thumbnails with icon fallback.
  - Explorer list/grid rows reuse image/video thumbnails.
  - Non-Android builds keep icon fallback through conditional imports for development/test runs.
  - Added widget coverage for thumbnail widgets in the Images library.
- Polished Explorer item layout:
  - Grid view now uses compact four-column tiles with purple folder icons.
  - Long-press opens item actions instead of rendering overflow buttons on every item.
- Added media library sorting:
  - Media libraries can sort by name, modified date, size, and type.
  - Media headers show the active sort order.
- Added extension-aware icons for known files:
  - PDF, Office documents, spreadsheets, presentations, text, code/data, archives, APK/AAB, and installer files now get more specific icons.
  - Known file icons use type colors, such as red PDFs, blue documents, green sheets/CSV, and red presentations.
- Moved media library scanning behind a repository boundary so presentation widgets no longer walk storage directly.
- Updated Home category shortcuts to open flattened folder groups, so matching folders nested deep in storage appear at the first level of the category view.
- Added Android APK icon extraction over MethodChannel so app files can show their real app icon with fallback.
  - `.apks`, `.xapk`, `.apkm`, and `.aab` now classify as app files and use Android app fallback icons.
- Updated category folder layouts:
  - Image and video categories use a three-column grid with larger thumbnails.
  - Other file categories use a compact four-column grid.
- Completed pending Android permission polish:
  - Permission checks now use the native all-files status bridge before falling back to `permission_handler` status.
  - Denied, permanently denied, and restricted states now show clearer recovery guidance.
- Completed pending UI polish:
  - Tightened mobile card/list density and icon button tap sizing.
  - Centralized file-type colors while keeping the black/purple theme direction.
- Updated README status so Settings is no longer described as a placeholder.

### Verified

- `dart format lib test`
- `flutter analyze`
- Targeted `flutter test test/features/search/file_search_controller_test.dart test/widget_test.dart`
- `flutter test`

### Pending Verification

- Real device/emulator testing of storage and transfer workflows.
- Performance testing for type-filter folder scans on large directory trees.

## 2026-07-24

### Completed

- Fixed back button navigation in Explorer:
  - `PopScope` now properly intercepts Android system back presses.
  - Back navigates up one folder level (e.g., `0→A→B` → `0→A`) instead of minimizing the app.
  - Back exits selection mode when items are selected.
  - Only allows minimize/pop when already at volume root.
  - Added `explorer_navigation.dart` helper module with `canNavigateUpInExplorer()` logic.
- Added breadcrumb navigation bar to Explorer:
  - Breadcrumb displays current path with home icon and segment links.
  - Clicking a non-terminal segment navigates to that folder.
  - Terminal segment is display-only (no tap).
  - Breadcrumb scrolls horizontally on narrow screens.
- Fixed subfolder/child count display:
  - Explorer repository now returns child count via `DirectoryListing`.
  - List/grid views display folder child count instead of generic "folder" text.
  - Count updated on each directory refresh.
- Enhanced entry actions menu:
  - Entry action sheet now includes rename/delete/move operations.
  - Actions properly queue operations through transfer controller.
  - Shared transfer presentation helpers ensure consistent operation icons.
- Added multi-select explorer workflow:
  - Selection mode with checkboxes in both list and grid views.
  - Select-all and clear-selection buttons in app bar when items selected.
  - Batch copy/move/delete operations through existing transfer queue.
  - Selection action bar at bottom with copy, move, delete buttons.
  - Proper state management for selection mode toggle.
- Added real category counts to Home dashboard shortcuts:
  - New `countEntriesByType()` method in StorageRepository interface.
  - Implemented recursive file counting in LocalStorageRepository with 5-level depth limit.
  - Fake repository returns sample counts for web/test builds.
  - Home shortcuts now display actual file counts instead of "Browse" placeholder.
  - Added `categoryCounts` FutureProvider for async count computation.
  - Loading spinner shown while counts are computed.
  - Graceful fallback to "Browse" text if count fetch fails.
- Updated test repositories to implement countEntriesByType for consistency.
- Fixed filter persistence when opening storage roots or switching volumes:
  - Clearing the active `explorerFilterTypeProvider` when opening a storage root from Home.
  - Clearing the filter when selecting a different storage volume in the Explorer volume switcher.
  - Ensures tapping a storage root shows the full listing instead of a previously-applied type filter view.
- Added type-only search discovery (ES-style file type shortcuts):
  - Home shortcuts now open Explorer at storage root with type filter enabled.
  - Explorer filter logic updated to always show folders (navigation containers) but only matching file types.
  - Folder structure/hierarchy is preserved; you navigate through real folders.
  - At each folder level, only files of the selected type are visible (plus all subfolders).
  - Type filter persists when navigating into subfolders, so nested folders also show only matching files.
  - Explorer flat list approach removed; performance-optimized by filtering at render time instead of collecting all matches.
  - Search still supports type-only flat discovery results when filters are used without a text query.
  - Storage root shortcut still clears filter to show full listing.

### Verified

- `flutter analyze` (0 errors, 4 lint warnings unrelated to changes)
- Code builds without compilation errors.
- Back button logic and breadcrumb navigation confirmed through code inspection.
- Selection mode UI and multi-select actions verified in code.
- Category count provider correctly wired to home shortcuts.

### Pending Verification

- Real device/emulator testing of all features end-to-end.
- Performance testing of category count computation on large directory trees.
- Verify shortcut counts update when navigating to different storage volumes.

## 2026-07-19

### Completed

- Created the Flutter application in `project/`.
- Set the Dart package name to `file_explorer`.
- Set the native application/package ID to `com.ajayff4.fileexplorer`.
- Set the visible app name to `File Explorer`.
- Added core app dependencies:
  - `flutter_riverpod`
  - `go_router`
  - `drift`
  - `sqlite3_flutter_libs`
  - `path_provider`
  - `path`
  - `build_runner`
  - `drift_dev`
- Replaced the generated Flutter counter app with the first app foundation:
  - App shell.
  - Responsive navigation.
  - Home dashboard.
  - Explorer screen.
  - Transfers screen.
  - Settings screen.
- Added fake storage data for early UI development.
- Added black and purple as the primary visual direction.
- Updated `README.md` with run, build, web, Android, desktop, test, and codegen commands.
- Added the first storage repository boundary:
  - `StorageRepository` interface.
  - Fake repository for web/fallback/sample data.
  - Local `dart:io` repository for supported local platforms.
  - Conditional repository factory so web builds avoid `dart:io`.
- Added `ExplorerController` to centralize directory loading and refresh behavior.
- Rewired Home and Explorer screens to consume repository-backed explorer state.
- Added folder tap navigation through the controller.
- Renamed leftover app widget naming from `EsFileExplorerApp` to `FileExplorerApp`.
- Added the first storage permission foundation:
  - `StoragePermissionState` domain model.
  - `StoragePermissionRepository` interface.
  - Fake permission repository for web/tests.
  - Permission-handler-backed repository for local/Android builds.
  - Conditional repository factory so web stays decoupled from `dart:io`.
  - Storage permission education/recovery card in Explorer.
- Added Android storage permission declarations for legacy read/write, Android 13 media reads, and Android 11+ all-files access.
- Added `permission_handler` dependency.
- Added tests for storage permission state mapping.
- Added Android storage browsing foundation:
  - Native MethodChannel for Android storage volume discovery.
  - Native storage capacity lookup using Android `StatFs`.
  - Native all-files access status bridge.
  - Dart `AndroidStoragePlatform` wrapper.
  - Android-aware `LocalStorageRepository` volume and summary lookup.
  - Parent-folder navigation from Explorer without moving above the current storage root.
- Added tests for Android storage platform channel mapping.
- Pinned Android `compileSdk` to `35` because `permission_handler_android` and `sqlite3_flutter_libs` require it.
- Documented Android SDK license and SDK 35 setup commands in `README.md`.
- Added exact Linux Mint `/usr/lib/android-sdk` `sdkmanager` commands for accepting licenses and installing Android SDK 35/build tools.
- Added storage root switching in Explorer:
  - Explorer state now tracks discovered storage volumes.
  - App bar storage selector opens any detected root.
  - Selected volume summary/listing state updates together.
  - Added controller coverage for opening a secondary storage root.
- Added the first transfer queue foundation:
  - Transfer task domain model for copy, move, delete, and rename.
  - Transfer controller with queue, destination, progress, completion, retry, cancel, and clear-finished transitions.
  - State-driven Transfer Manager screen.
  - Explorer entry action sheet that queues file operation intents instead of mutating files directly.
  - Shared transfer presentation helpers for operation icons and status colors.
  - Unit tests for transfer controller state transitions.
- Updated `README.md` Android APK build commands to show explicit debug and release variants.
- Added first transfer executor foundation:
  - Transfer executor interface.
  - Conditional fake/local executor provider.
  - Local `dart:io` executor for copy, move, rename, and recursive delete.
  - Controller auto-runs ready queued tasks and keeps copy/move waiting for destination.
  - Tests for controller execution flow and local file operations.
- Added copy/move destination workflow:
  - Explorer shows a pending destination banner for copy/move tasks.
  - `Paste here` assigns the current folder as the destination and starts the queued task.
  - `Cancel` cancels the pending task.
  - Explorer refreshes when a completed task touches the current folder.
- Added transfer destination conflict handling:
  - Existing destinations fail with a typed `destinationExists` error by default.
  - Transfer Manager exposes `Skip`, `Replace`, and `Keep both` actions for destination conflicts.
  - Local copy, move, and rename operations share one conflict policy resolver.
  - `Keep both` writes to a unique `name (1).ext` style path.
  - Added executor and controller tests for conflict policy behavior.
- Added Drift database foundation for transfer persistence:
  - Added app database setup and generated Drift schema code.
  - Added `transfer_task_rows` table for transfer queue/history data.
  - Added transfer task store boundary with Drift-backed IO implementation.
  - Kept web/fallback builds on an in-memory transfer task store.
  - Transfer controller now saves queue, progress, failure, completion, and clear-finished changes.
  - Transfer controller hydrates saved queue/history on startup.
  - Interrupted `running` tasks restore as failed instead of staying stuck as active.
  - Added controller coverage for loading history, restoring interrupted work, and persisting loaded queued work.
- Added favorites/bookmarks foundation:
  - Added persisted `favorite_location_rows` Drift table with schema version 2 migration.
  - Added favorite location entity, store boundary, Drift IO store, and in-memory fallback store.
  - Added `FavoritesController` for loading, adding, removing, and toggling favorite folders.
  - Added Explorer star action for the current folder.
  - Added Home favorites section with open/remove actions.
  - Added controller tests for loading, toggling, and favorite ordering.
- Added recent locations/history foundation:
  - Added persisted `recent_location_rows` Drift table with schema version 3 migration.
  - Added recent location entity, store boundary, Drift IO store, and in-memory fallback store.
  - Added `RecentsController` for loading, recording, removing, and clearing recent folders.
  - Explorer now records successfully opened folders.
  - Home recent section now shows persisted folder history instead of current directory entries.
  - Added tests for recent loading, deduping, open counts, remove/clear, sorting, and Explorer recording.
- Added search foundation:
  - Added Search route and screen.
  - Added debounced file search controller.
  - Search traverses the current folder tree through `StorageRepository`.
  - Search matches file/folder names and paths.
  - Search uses result/depth caps and ignores unreadable folders.
  - Slow stale searches cannot overwrite newer query results.
  - Result taps open folders directly or open the parent folder for files.
  - Added tests for matching, sorting, clearing, and stale search cancellation.
- Added search filters and scope polish:
  - Added current folder vs storage root scope selector.
  - Added type filter chips for folders, images, videos, audio, documents, archives, and apps.
  - Added result count header.
  - Improved loading state from a bare progress bar to a list tile state.
  - Added tests for type filters and explicit search scope.
- Added indexed search persistence:
  - Added persisted `search_index_entry_rows` Drift table with schema version 4 migration.
  - Added search index store boundary with Drift-backed IO implementation and in-memory fallback.
  - First search for a scope builds an index from the storage repository.
  - Later searches reuse the stored index instead of walking storage again.
  - Search UI now shows an indexing state during first index build.
  - Added test coverage for index reuse.
- Added manual search reindex controls:
  - Search screen now exposes a reindex action.
  - Reindex clears the current scope index and rebuilds it from storage.
  - Added test coverage for clearing stale indexed results.
- Added automatic search index invalidation:
  - Search index stores can clear indexes that overlap changed paths.
  - App root listens for completed transfer tasks and invalidates affected search indexes.
  - Added test coverage for transfer-driven index invalidation.
- Added settings foundation:
  - Added persisted `setting_rows` Drift table with schema version 5 migration.
  - Added typed `AppSettings` model and setting keys.
  - Added settings store boundary with Drift-backed IO implementation and in-memory fallback.
  - Added `SettingsController` for loading, updating, and resetting settings.
  - Replaced placeholder settings with grouped Explorer, Transfers, and Search toggles.
  - `Use indexed search` now controls whether search uses the persisted index.
  - Added controller tests for defaults, persistence, and reset.
- Wired settings into app behavior:
  - `Show hidden files` now controls dot-prefixed explorer entries through a shared entry filter.
  - `Confirm destructive actions` now controls whether delete queues immediately or asks first.
  - `Show transfer station` now controls the Home transfer status tile.
  - `Show folders only in history` now filters Home recents and allows file history when disabled.
  - Added `isFolder` to recent history persistence with Drift schema version 6 migration.
  - Search result taps can record file recents when file history is enabled.
  - Added tests for explorer entry filtering and file recent recording.
- Added Explorer sorting:
  - Added a shared `sortExplorerEntries` helper for folder-first sorting.
  - Added sort options for name, modified date, size, and type.
  - Added an Explorer app bar sort menu shared by list and grid views.
  - Added tests for name, size, and modified-date ordering.
- Added app branding assets:
  - Added the source logo at `assets/brand/logo.png`.
  - Added `flutter_launcher_icons` configuration.
  - Generated launcher icons for Android, iOS, web, Windows, and macOS.
  - Updated web app icon assets and manifest colors.

### Verified

- `dart format lib test`
- `flutter analyze`
- `flutter test`
- `dart run build_runner build --delete-conflicting-outputs`
- `flutter build web`
- `flutter build apk --debug` (confirmed locally by user)

### Pending

- Replace permission-handler all-files check with a dedicated Android platform service if we need deeper settings/result handling.
- Verify real Android directory browsing on a device/emulator.
- Continue UI polish using reference screenshots.
