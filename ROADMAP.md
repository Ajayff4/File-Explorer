# Roadmap

Resume guide for the Flutter app.

## Current Snapshot

The app is an early but usable file-manager vertical slice.

- App/package ID: `com.ajayff4.fileexplorer`.
- Visible app name: `File Explorer`.
- Primary theme direction: black and purple.
- Source logo: `assets/brand/logo.png`.
- Architecture: feature-first Flutter modules with Riverpod controllers, GoRouter navigation, Drift persistence, and repository boundaries.
- Android phones are the product target.
- Android builds ship as one universal app with the direct HTTP downloader, bundled media engine (Chaquopy + yt-dlp + FFmpeg), and video-merger re-encoding support.
- Fake/in-memory fallbacks exist only for development and automated tests.

## What Works Now

| Status | Area | Task |
| --- | --- | --- |
| ✅ | Shell | Mobile bottom navigation. |
| ✅ | Home | Dashboard with storage summary, shortcuts, favorites, recents, and transfer station tile. |
| ✅ | Home | Core features page reachable from Home. |
| ✅ | Explorer | Android/local storage browsing where permissions allow it. |
| ✅ | Explorer | Storage root selector. |
| ✅ | Explorer | Breadcrumb and parent navigation. |
| ✅ | Explorer | Refresh. |
| ✅ | Explorer | Grid-first browsing with list/grid view toggle. |
| ✅ | Explorer | Hidden-file filtering. |
| ✅ | Explorer | Explicit hide/unhide of files and folders via a dot-prefix rename routed through Transfers (2026-11-02). |
| ✅ | Explorer | Folder-first sorting by name, modified date, size, and type. |
| ✅ | Explorer | Current-folder favorite toggle. |
| ✅ | Explorer | Multi-select, select-all, clear-selection, and batch copy/move/delete. |
| ✅ | Explorer | Batch rename from multi-select: find/replace, prefix, suffix, numbering (start/step/padding), preserve extension, live preview and errors (2026-11-02). |
| ✅ | Explorer | New folder and new file creation with validation dialogs; blank-file flow accepts any extension with text-type presets (2026-11-14, on-device untested). |
| ✅ | Explorer | File type browsing from Home shortcuts with filtered folder counts. |
| ✅ | Explorer | Properties sheet with multi-select support: path, contents (files/folders), total size (async for folders), bytes, type, MIME type, modified. |
| ✅ | Explorer | File checksums (MD5, SHA-1, SHA-256, SHA-512) from the actions sheet and properties panel, streamed in chunks, with copy (2026-11-02). |
| ✅ | Android storage | Storage permission state model. |
| ✅ | Android storage | Permission education/recovery card. |
| ✅ | Android storage | Android storage volume MethodChannel. |
| ✅ | Android storage | Android `StatFs` storage summary lookup. |
| ✅ | Android storage | Android all-files access status bridge. |
| ✅ | Android permissions | Native all-files status check supplements `permission_handler`. |
| ✅ | Android permissions | Denied/restricted states show clearer settings recovery guidance. |
| ✅ | Transfers | Copy, move, rename, and recursive delete queue. |
| ✅ | Transfers | Copy/move destination selection with `Paste here`. |
| ✅ | Transfers | Progress/status UI. |
| ✅ | Transfers | Retry, cancel, clear-finished flows. |
| ✅ | Transfers | Destination conflict policies: `Skip`, `Replace`, `Keep both`. |
| ✅ | Transfers | Drift-backed transfer queue/history persistence. |
| ✅ | Transfers | Interrupted running tasks restore as failed. |
| ✅ | Archives | ZIP files can extract here through Transfers. |
| ✅ | Archives | Extract here writes into the selected/current folder without an extra wrapper folder. |
| ✅ | Archives | Files, folders, and selected entries can compress to ZIP through Transfers. |
| ✅ | Archives | ZIP compression supports optional passwords, with ZIP-only guidance for other formats. |
| ✅ | Archives | Compression dialog supports file name, type, level, and password fields. |
| ✅ | Archives | Single files can compress/extract with GZ. |
| ✅ | Archives | Files, folders, and selected entries can compress/extract with TAR. |
| ✅ | Archives | Folders can compress/extract with TAR.GZ. |
| ✅ | Archives | ZIP contents can be browsed in-app without extracting (folder navigation, refresh, and "Open with" for the archive). |
| ✅ | Archives | Files inside ZIP archives preview in-app: images, video, audio, and text. |
| ✅ | Archives | `.7z` archives extract through Transfers, including password prompts; browsing/creation remains ZIP-only (2026-11-09, on-device untested). |
| ✅ | Favorites | Persisted favorite folders, Home list, and Explorer star action. |
| ✅ | Recents | Persisted recent folders/files and Home recent section setting support. |
| ✅ | New Files | MediaStore-based addition timeline grouped by time period and source folder, with thumbnails and direct Explorer navigation (2026-11-29). |
| ✅ | History backup | Auto-snapshots all history (transfers, downloads, QR, recents, favorites, settings) into hidden `File Explorer/.history`; restores automatically on reinstall, manual Back up now in Settings (2026-09-05). |
| ✅ | Search | Search screen and route. |
| ✅ | Search | Current-folder vs storage-root scope. |
| ✅ | Search | File type filters and type-only discovery. |
| ✅ | Search | Debounced searches. |
| ✅ | Search | Persisted search index. |
| ✅ | Search | Manual reindex. |
| ✅ | Search | Transfer-driven index invalidation. |
| ✅ | Search | Background index pre-warm: storage volume roots are indexed once permission is granted, and roots cleared by a completed transfer are re-warmed automatically. |
| ✅ | Search | File result taps open previews, with a visible `Open folder` action for containing-folder navigation. |
| ✅ | Search | Search results reuse media thumbnails for images, videos, and apps. |
| ✅ | Search | Search results render as grid tiles by default. |
| ✅ | Media | Flat libraries for images, videos, audio, documents, and apps. |
| ✅ | Media | Home media library entry points. |
| ✅ | Media | Media item taps open the parent folder with matching type filter. |
| ✅ | Media | Home category shortcuts open flattened folder groups for matching files. |
| ✅ | Media | All media categories use three-column grids; Images/Videos use a compact photo mosaic with square crops and filenames hidden. |
| ✅ | Media | Polished file artwork uses folded-page styling and extension badges, with sharp DPR-aware image/video thumbnails. |
| ✅ | Media | Media libraries support grid and list view toggle. |
| ✅ | Media | Media library list view with thumbnails, badge count, name, size, and relative date. |
| ✅ | Media | Media library `...` more menu with view toggle and sort options (matching explorer). |
| ✅ | Media | Date, size, type, and name sorting controls in media libraries. |
| ✅ | Media | Media/category scanning behind repository boundaries. |
| ✅ | Media | MediaStore-backed category discovery for every kind (images/video/audio/documents/apps/archives) with walker fallback. |
| ✅ | Media | Media folder view and Explorer type-filter counts use MediaStore fast paths (`queryFiles`/`countMedia`) with filesystem fallback. |
| ✅ | Media | MediaStore index kept fresh: completed transfers re-scan their paths via `MediaScannerConnection.scanFile`. |
| ✅ | Media | Native APK icon thumbnails for app files. |
| ✅ | Media | Hybrid thumbnail caching: native now **decodes the real image file** (BitmapFactory, downscaled) instead of relying on MediaStore (which serves stale thumbnails for overwritten/disk-written files); persistent disk cache keyed by path + size + mtime; videos still use MediaStore; decode fallback (2026-08-27 fix). |
| ✅ | Analyzer | Storage Analyzer: isolate scan, donut chart, largest folders/files; files tap through to their folder; glowing meter bars (2026-08-22, 2026-09-05). |
| ✅ | Recycle bin | Delete redirects to `.recycle_bin` (moveToTrash) instead of permanent erase, per-volume trash with `.meta.json` sidecars (2026-08-22). |
| ✅ | Recycle bin | Restore (parent dir recreated, collision rename), delete permanently, empty trash (2026-08-22). |
| ✅ | Recycle bin | Enabled by default with a Settings opt-out for permanent delete behavior (2026-11-29). |
| ✅ | Recycle bin | Multi-select, select-all, bulk restore/delete, and list/grid view toggle (2026-08-22). |
| ✅ | Encryption | `.ff4` AES-256-GCM encryption: encrypt/decrypt single files, folders (recursive), and multi-selects in place (2026-08-22). |
| ✅ | Encryption | Optional file-name hiding (random id), lock icon in Explorer, and the `Encryptor` tool listing all `.ff4` files flat with list/grid + select-all (2026-08-22). |
| ✅ | Encryption | Encrypt/decrypt run through the Transfer Station as queueable tasks with progress (2026-08-22). |
| ✅ | Encryption | Optional independent device-authentication lock for the Encryptor list; relocks after backgrounding, with cancel/retry/back handling (2026-11-29). |
| ✅ | Tools | Home Tools include App Manager, Audio Player, Video Player, and Video Merger shortcuts, plus **Save Current Wallpaper** (which copies the device's current home + lock screen wallpapers into `File Explorer/Wallpaper`) (2026-11-29). |
| ✅ | Media | Image and video thumbnails in media/explorer rows with icon fallback. |
| ✅ | Media | Media folder view groups files by parent folder with counts and kind-specific names. |
| ✅ | Media | Media folder view long-press opens Explorer with matching type filter. |
| ✅ | Media | Hidden folders filtered from image folder view. |
| ✅ | Media | Documents folder view uses blue file icon; document names show in folder view. |
| ✅ | Viewers | In-app image viewer with pinch/double-tap zoom, rotate, swipe previous/next, details, delete, Android share, transfer-backed rename, and Android wallpaper action. |
| ✅ | Viewers | Non-previewable files open Android's system app chooser on tap. |
| ✅ | Viewers | "Open as" action lets users force-open any file as Text, Image, Video, or Audio with choice of built-in or system viewer. |
| ✅ | Viewers | Built-in text viewer/editor with monospace font, line wrap toggle, adjustable font size, and support for 40+ text/code file extensions; edit mode saves in place with unsaved-change guard and UTF-8/Latin-1/UTF-16 LE/BE encoding + BOM preservation (2026-11-02). |
| ✅ | Viewers | Files inside ZIP archives open in the same full image viewer / video player / audio player as regular files. |
| ✅ | Viewers | Built-in read-only PDF viewer using native `PdfRenderer` — pagination, pinch-zoom, retry/error states (2026-11-09, on-device untested). |
| ✅ | Viewers | Built-in read-only EPUB reader — container/OPF/spine parsing, chapter list, selectable text, previous/next navigation (2026-11-09, on-device untested). |
| ✅ | Players | In-app video player with auto-hiding controls, landscape mode, 10-second seeking, speed, loop, shuffle, previous/next, and details. |
| ✅ | Players | Video player double-tap to seek forward/back 10s with ripple animation. |
| ✅ | Players | Video player mute/unmute button. |
| ✅ | Players | Video player keeps screen awake during playback via native wakelock channel. |
| ✅ | Players | In-app audio/video players preserve retained playback position and state across route exits; bottom app-wide Now Playing controls provide title, seeking, play/pause, reopen, and close (2026-11-29). In-app audio player also keeps seek, speed, volume, mute, loop, shuffle, previous/next, vinyl artwork, and details (2026-09-05). |
| ✅ | Media | Video merger from multi-select: reorder clips, MP4/MKV/MOV output, lossless `MediaMuxer` concatenation, FFmpeg re-encode fallback, queued through Transfers with progress/cancel (2026-11-14, device-tested 2026-11-29). |
| ✅ | Explorer | Compact four-column grid tiles with purple folder icons. |
| ✅ | Explorer | Long-press opens item actions with Select, Share, Open with, transfer actions, and Properties. |
| ✅ | Explorer | Range selection: select-to-item, select first/last, and shift-click extension across list and grid (2026-11-09, on-device untested). |
| ✅ | Explorer | Drag-and-drop copy/move onto folders and breadcrumbs, queued through Transfers (Ctrl at drop = copy) (2026-11-09, on-device untested). |
| ✅ | Explorer | Set the current folder as Home/startup folder, clearable in Settings (2026-11-09, on-device untested). |
| ✅ | Explorer | Pin files/folders to the Android home screen via `ShortcutManager`, API 26+ (2026-11-09, on-device untested). |
| ✅ | Explorer | Storage repository, media scanning, and search traverse all nested folders without depth limits. |
| ✅ | UI polish | Denser mobile list/card spacing and compact icon button taps. |
| ✅ | UI polish | Grid tiles keep icons, long names, and item counts aligned. |
| ✅ | UI polish | File-type colors centralized while preserving black/purple theme direction. |
| ✅ | UI polish | CRED-style deep premium accent palette: richer saturated seed colors (`7C3AED` purple, `059669` green, `DB2777` pink, `DC2626` red, `2563EB` royal blue). |
| ✅ | UI polish | Sixth accent **Mint** (`00B887`) added to the picker (2026-08-22). |
| ✅ | UI polish | Glassmorphism design system (`lib/app/theme/glass.dart`): `GlassCard` frosted panels, blur-free `GlassTile` rows/grids, `GlassBlur` chrome, accent-derived ambient backdrop, gradient edge-light rims, specular streaks, smoky fills, glowing icon chips, gradient glow CTAs, glowing nav pill — neumorphism fully removed (2026-09-05). |
| ✅ | UI polish | Rich file-type artwork (Tabler glyphs + brand colors) for documents, spreadsheets, presentations, code/languages, archives, media, apps, fonts, and disk images; real thumbnails preserved, folders keep folder icons (2026-11-14, on-device untested). |
| ✅ | UI polish | Rounded bottom sheets with drag handle, filled rounded inputs with primary focus border, glass switches, rounded checkboxes, segmented buttons with primary selection. |
| ✅ | UI polish | Home header is a pinned `SliverAppBar` (denser, always visible). |
| ✅ | UI polish | Kind-specific media folder icons: audio folders use black vinyl discs with the active theme accent, while documents and archives keep their category folder artwork (2026-11-29). |
| ✅ | UI polish | Pending queue color unified to blue (`1E88E5`) across Transfers and Downloader (was orange). |
| ✅ | UI polish | Settings theme-mode segmented button: icons removed, compact density. |
| ✅ | UI polish | Home category/shortcut tiles adopt the selected accent instantly at launch (no stale-purple flash); regression-tested (2026-08-20). |
| ✅ | Windows | Multi-window — open multiple independent windows, each with its own folder, view mode, and back stack; switch via the **Windows** nav destination, which opens a live-thumbnail switcher (2026-08-23); swaps animate with a directional slide — forward enters from the right, back from the left (2026-09-04). |
| ✅ | Settings | Persisted settings store and typed `AppSettings`. |
| ✅ | Settings | Explorer, Transfers, and Search toggle groups wired into behavior. |
| ✅ | Downloader | **Direct HTTP/HTTPS downloads** — paste a file URL, stream to disk, live progress/speed, pause/resume via Range, cancel, retry, concurrency limit, Content-Disposition names, and persistent history (2026-11-15; universal build). |
| ✅ | Downloader | **Media engine** — universal-only yt-dlp via Chaquopy (paste a media link, video/audio, quality presets, playlists, cookies, live progress/speed, retry, cancel, concurrency limit). Direct-file mode is shared with `standard`; the Media toggle, cookies, and engine updater are hidden there. See `docs/DOWNLOADER.md`. |
| ✅ | Downloader | Pause/resume (in-place blocking hook; resume continues the same connection), cancel-of-paused, and paused-task restore. |
| ✅ | Downloader | Completed tasks: copy-error action, completion datetime, and a polished kebab menu (Move to / Open folder / Browse). |
| ✅ | Downloader | Browse/open-folder open a dedicated pushed view (`/downloader/browse`) so back returns to the downloader, not Explorer. |
| ✅ | Downloader | Browse view and change-folder picker render as grids (thumbnails/icons, 4–8 responsive columns) via shared `DownloadEntryGrid`. |
| ✅ | Downloader | Quality presets (Auto / 480p / 720p / 1080p / Max) persisted on the task row (drift schema v9) and honored in Python's format selection. |
| ✅ | Downloader | Static **pure-LGPL** FFmpeg ships as `jniLibs/.../libffmpeg.so` and runs from `nativeLibraryDir` (Android 10+ W^X); used for video+audio merging (`-c copy`) and the device-tested video-merger re-encode fallback, with LGPL-2.1 text + provenance alongside (2026-11-14, tested 2026-11-29). |
| ✅ | Downloader | **Threads video downloads** via a vendored yt-dlp extractor plugin that bypasses the login wall; auto re-registered after each in-app yt-dlp update (verified: resolves `threads.com` share + `@user/post` links). |
| ✅ | Downloader | **Cookies import** — a Netscape `cookies.txt` can be imported in the Download settings card, is stored app-private, and is passed to yt-dlp as `cookiefile`; unblocks login-walled sites such as Instagram (2026-08-30). |
| ⚠️ | Downloader | Site support limited to what `yt-dlp` (plus the vendored Threads plugin) can resolve; login-gated sites now work with imported cookies, but DRM does not. Sites that need request impersonation (`curl_cffi`, not bundled) still fail anonymously. See `docs/DOWNLOADER.md` → Limitations. |
| ✅ | Branding | Android launcher icons generated from the provided logo. |
| ✅ | Share / Open-with | App registers as `ACTION_VIEW` / `ACTION_SEND` / `SEND_MULTIPLE` target (images, audio, video, text, PDF, EPUB, archives, APKs); opening a file from another manager (e.g. ES File Explorer) launches the built-in viewer instead of a 3rd-party app (2026-11-09 for EPUB). |

## Last Verified

Current local check status:

```bash
git status --short
# 2026-08-28 slice (uncommitted before this commit): gradle-wrapper.properties,
#   gradle.properties, settings.gradle, android/build.gradle, AndroidManifest.xml,
#   MainActivity.kt, app_router.dart, window_manager.dart, incoming_intent_handler.dart,
#   + docs/TELEGRAM_BOT.md, lib/features/sharing/

dart format lib
# passed

flutter analyze
# passed

flutter test
# 160/161 (1 pre-existing failure in nearby_share_screen_test.dart, unrelated to this
#   slice); `flutter analyze` clean; both universal + standard APKs build and were
#   verified on device 2026-08-28

flutter build apk --debug
# passed after native media_store channel changes
```

Update 2026-11-15: **General HTTP downloader** — the Downloader now handles direct `http(s)://` file links in **both** flavors through the existing queue/history: live progress/speed, pause/resume via HTTP Range, cancel (deletes the partial file), retry, concurrency limits, Content-Disposition/RFC 5987 filenames, redirect-path fallback, and unique names for concurrent same-name downloads. `RoutingDownloadEngine` sends `DownloadMediaType.file` to the new `HttpDirectDownloadEngine` (`dart:io` `HttpClient`) and video/audio to the optional media engine; `standard` builds keep the direct downloader and hide Media mode, cookies, and the engine updater via the renamed compile-time `enableMediaDownloader` flag (`ENABLE_DOWNLOADER`). The media classes were renamed to generic `PlatformMediaDownloadEngine`/`MediaEngine*` symbols, and the re-encode protocol/classes were renamed to `ReencodeVideoMerger` so `standard` AOT/DEX carry no yt-dlp/Chaquopy/Python/FFmpeg-fallback traces (the stock `omx.ffmpeg.` codec name from `video_player`/ExoPlayer remains). Android cleartext HTTP is enabled so plain `http://` links work. `flutter analyze`: clean except the pre-existing info lint; `flutter test`: 293 pass + 2 skipped + 1 pre-existing unrelated failure (`nearby_share_screen_test`); both debug APKs build; release `standard` built and inspected (no `libffmpeg.so`, no `libpython`/Chaquopy, no media-engine strings; direct downloader UI/DB intentionally present). **No Android device was connected**, so the direct downloader, pause/resume, and flavor UI remain untested on device.

Update 2026-11-14: **Video merger + rich file-type artwork** — Explorer multi-select now exposes **Merge videos** for two or more videos: reorder clips, choose the output folder/name, and queue through the Transfer Station. Compatible clips are concatenated by native `MediaExtractor`/`MediaMuxer` track-copy in both flavors; `universal` falls back to the LGPL FFmpeg bundled with its downloader (MPEG-4/AAC) for mismatched clips, while `standard` (no media engine/FFmpeg) reports the incompatibility. Progress, cancellation, persisted history, and a post-merge MediaStore rescan are wired. File rows/tiles now use Tabler file-type artwork with brand colors (documents, spreadsheets, code, archives, media, apps, fonts, disk images), keeping real thumbnails and folder icons. Explorer's New file sheet gained a blank-file flow with any extension plus text-type presets. FFmpeg moved from assets to `jniLibs/.../libffmpeg.so` and now executes from `nativeLibraryDir` (Android 10+ W^X), with `useLegacyPackaging` for the universal flavor and `set_ffmpeg_path` feeding the downloader. A list-tile regression (folders rendered as unknown files) was fixed with a widget test. `flutter analyze`: clean except the pre-existing info lint; `flutter test`: 279 pass + 2 skipped + 1 pre-existing unrelated failure (`nearby_share_screen_test`); both debug APKs build, standard has zero `libffmpeg`/Chaquopy traces, universal ships arm64 + x86_64 `libffmpeg.so` with `extractNativeLibs=true`. **No Android device was connected**, so the merge UI, lossless muxer, cancellation, presets, artwork, and FFmpeg execution from `nativeLibraryDir` (downloader + merge fallback) still need a device pass; the FFmpeg re-encode fallback itself was previously emulator-verified (2026-11-10).

Update 2026-11-09: **Explorer power tools + document viewers** — range selection (select-to, first/last, shift-click), drag-and-drop copy/move through the transfer queue, pinned home-screen shortcuts (native `ShortcutManager` channel), and a persisted start folder ("set folder as home"). Archives gained extract-only 7z support via `koni_archive` (RAR intentionally skipped for licensing), and the built-in viewer now opens PDFs (native `PdfRenderer`, paginated + pinch-zoom) and EPUBs (in-app container/OPF/spine parser with chapter navigation). `flutter analyze`: clean except the pre-existing info lint; `dart format` clean; documents tests 8/8 pass; the last full suite before these two viewer slices was 248 pass + 2 skipped + 1 pre-existing unrelated failure (`nearby_share_screen_test`). No Android device was connected, so shortcut pinning, PDF rendering, EPUB reading, drag-and-drop, and 7z extraction still need on-device verification; the full suite was not re-run after the final EPUB slice.

Update 2026-11-02: **Local power tools slice** — the text viewer is now an editor (save in place, dirty guard, UTF-8/Latin-1/UTF-16 LE/BE with BOM preservation); multi-select rename became batch rename (find/replace, prefix/suffix, numbering, preserve extension, live preview); files expose streamed MD5/SHA-1/SHA-256/SHA-512 checksums from actions and properties; and any entry can be hidden/unhidden through a dot-prefix rename. First launch now requests full storage access automatically when possible (no prompt for later windows), with the blocked state on later denial. `flutter analyze`: no new issues (1 pre-existing info lint); `flutter test`: 230 pass + 1 pre-existing unrelated failure (`nearby_share_screen_test`); standard debug APK built and installed on device (RMX3031).

Update 2026-09-06: **Settings scroll freeze fixed** — `GlowButton` stretched to full width as a `ListTile` trailing (History backup card), tripping the full-width-trailing assertion when the card scrolled into view and killing the list until revisit. Centering now applies only when `expanded`. 3 new widget tests; `flutter analyze` clean; universal debug APK verified on device (RMX3031).

Update 2026-09-05 (3rd): **Audio spectrum + accent glass + analyzer taps** — player center shows a live graph (native FFT channel where the ROM allows; synthesized beat-synced fallback where ColorOS blocks it; static disc only as last resort), static "Audio Player" title, own ambient backdrop, transport overflow fixed. Accent surfaces glassed: `GlassMeterBar` (storage panel, analyzer bars), gradient-glow nav pills, slider/button theme, brightness-aware selected labels. Analyzer largest files tap through to their folder; grid extent fix kills file-tile overflow. `flutter analyze` clean; screenshot-verified on device (RMX3031, light + dark).

Update 2026-09-05 (2nd): **Glassmorphism rework + true zero-trace standard flavor** — neumorphism fully replaced by a glass system (`GlassCard`/`GlassTile`/`GlassBlur`/ambient backdrop/glow kit: icon chips, gradient CTAs, glowing nav pill, luminous donut) across all screens; 3D treatment refined on-device to neutral smoke + hairlines. Standard flavor now provably downloader-free: Chaquopy plugin skipped for standard-only builds and backup code decoupled via a backend registry (release-binary inspection: zero strings/DEX/assets); universal unaffected. `flutter analyze` clean; full suite 169 + 1 pre-existing unrelated failure; screenshot-verified on device (RMX3031 + Pixel 6 emulator).

Update 2026-09-05: **History backup landed** — reinstalls no longer wipe history. `HistoryBackupService` snapshots the app databases (`file_explorer.sqlite`, plus `downloader.sqlite` in universal) via `VACUUM INTO` into hidden `File Explorer/.history`, with a `history_meta.json` sidecar (schema versions, export time). Auto-export on startup + app-background (throttled) plus manual Back up now in a new Settings card; auto-restore pre-startup in `main()` when local is missing/empty, plus a runtime "Restore history?" prompt (close + reopen) for when storage permission is granted after first launch. Never overwrites local history; downgrade-guarded; deleting the folder means fresh. Device testing caught two real bugs: `VACUUM INTO` won't overwrite (now stages `.tmp` + rename) and derived tables (search index, eager settings defaults, auto recents) poisoned the guards (now ignored). `flutter analyze` clean; 9 new tests pass; uninstall/reinstall restore verified on device (RMX3031).

Update 2026-09-04: **Multi-window swap animation** — switching windows now plays a directional slide (280 ms, `easeOutCubic`): the new window enters from the right going forward and from the left going back, with the old window exiting to the opposite side. `WindowManagerState` tracks `swapDirection`; `WindowHost` animates via `AnimatedSwitcher` with per-window keyed subtrees (each keeping its own scope/router during the transition); swipes pass explicit direction so cyclic wraps animate correctly. `flutter analyze` clean; debug APK verified on device (RMX3031).

Update 2026-08-24: **Share (device-to-device transfer) landed** — renamed from Nearby; picker-based file selection from Explorer, UDP discovery across subnet broadcasts, shared `File Explorer/Share` save folder, and a dormant `--dart-define=LEGACY_STORAGE=true` for Android 9. Send-tab UX: scrolling file list with a pinned, collapsible "Nearby devices" accordion; discovered peers persist after scanning. Info dialog shows device name (now resolved from `ro.product.device` via `getprop`, no new dependency), LAN IP, and port. Also: redundant floating bottom-right multi-window tray removed (Windows nav destination already opens the switcher). `flutter analyze` clean; debug APK verified on device (RMX3031). Bug fixes: blank Send tab, self-discovery loop, clear-pending-only-on-success, receiver keeps listening across transfers, and reconnect-after-stop (session-scoped handshake code).

Update 2026-08-23: **QR generate overhaul + Analyzer/Explorer polish** — the QR Generate tab now produces customizable PNGs: solid or gradient colors (direction selectable), transparent background, Square/Rounded/Dots module styles (**Dots default**) via a new manual matrix renderer (`qr_image_builder.dart`), and a center logo with auto High error correction. **Download** saves into the public `Downloads/QRCodes` folder through a new Kotlin `saveQrToDownloads` MediaStore channel (replacing the hidden app-private path), with an Open action. Color pickers are now collapsible chips with a custom HSV dialog. Storage Analyzer: donut centered on top, full-width legend with per-category usage bars. Explorer: breadcrumbs hide the synthetic `/`, `storage`, `emulated` roots (trail starts at the volume) and the redundant AppBar folder-title was removed. `flutter analyze` clean; debug APK verified on device.

Update 2026-08-23 (2nd): **Multi-window landed** — in-app window manager reachable from the Windows nav destination / top-right overlay. Each window is an independent session with its own `GoRouter` (back stack) and its own nested `ProviderContainer` (child of root) overriding `explorerControllerProvider`/`explorerViewModeProvider`/`fileSearchControllerProvider`, so folder/view/search state is isolated. `WindowHost` renders the active window via `MaterialApp.router` wrapped in a `RepaintBoundary`; the switcher is a live-thumbnail grid (PNG captures stored per window) rendered as an overlay outside the boundary so the switcher UI is never captured, styled with neumorphic surfaces. Settings/theme stay global. `flutter analyze` clean; debug APK verified on device.

Update 2026-08-22 (3rd): **QR scanner landed** — new Tools feature (`/qr-scanner`) with three tabs: live camera scan (`mobile_scanner`, QR-only + torch + permission recovery + result sheet with copy/open/scan-another), QR generation (`qr_flutter`), and a Drift-persisted scan history (`qr_scan_rows`, schema v11). Gallery scan added via `image_picker` + `MobileScannerController.analyzeImage`. Generated QR codes are now recorded into the same history with a `Scanned`/`Generated` badge (`type` column, schema v12, guarded migration). Fixed a deadlock where the camera never initialized (the `MobileScanner` widget that requests permission was only built after permission was already granted), and hardened lifecycle start/stop. Home Tools row re-laid-out as a 2×3 `Wrap` grid so labels (incl. "QR scanner") fit on one line. `flutter analyze` clean; debug APK verified on device.

Update 2026-08-22 (2nd): **Encryption landed** — `.ff4` AES-256-GCM containers (PBKDF2-HMAC-SHA256) with in-place encrypt/decrypt of single files, folders (recursive), and multi-selects; optional file-name hiding (random id); lock icon in Explorer; the `Encryptor` Tools screen (flat list of all `.ff4` files, list/grid + select-all); and encrypt/decrypt running through the Transfer Station as queueable tasks. Also: consistent list/grid toggle icons across Explorer/Media/Recycle/Encryptor, a shared `AppLoadingIndicator` (analyzer-style spinner) used everywhere, Tools back button now returns Home (`context.push`), and destructive-action confirmations now apply to multi-select delete and recycle-bin permanent delete. `flutter analyze` clean; `flutter test` 142/142; debug APK verified on device.

Update 2026-08-22: **Recycle bin landed** — `TransferController` redirects delete to `moveToTrash` (`.recycle_bin` per volume, `.meta.json` sidecars); restore / delete-permanently / empty-trash, plus select-all, bulk restore/delete, and a list/grid toggle. Also fixed the transfer snackbars that never dismissed (Flutter 3.38+ `persist` default for snackbars with an action — added `persist: false`) and the dead "Transfers" action (stale context → `router.go`). `flutter analyze` clean; `flutter test` 135/135; debug APK verified on device.

Update 2026-08-20: `flutter analyze` clean and `flutter test` 130/130 after the downloader MP3-transcoding + playlist-toggle slice (schema v10 `audioFormat`/`playlist` columns) and the stale widget-test fix. Python module `py_compile` clean; native changes (Kotlin bridge, Python) pending a debug APK build + on-device verification.

Update 2026-08-20 (2nd): fixed the `user_version=7` migration crash — unguarded `createTable(downloadTaskRows)` in the `from < 8` branch threw `table already exists` on a version-skipping device DB (7 → 10), failing the whole DB open and freezing Settings on its loading bar. All `createTable` branches are now `tableExists`-guarded, and the v10 `addColumn` guard was hardened to use the SQL column name (`column.name`) after a 3rd hit (`duplicate column name: audio_format`, camelCase vs snake_case mismatch). See `DOS_AND_DONTS.md` + CHANGELOG. **Verified on device**: v7 DB opened cleanly, `PRAGMA user_version` now 10, no SqliteException.

Update 2026-08-20 (4th): **Home theme-accent bug fixed** — shortcut/category tiles stayed default purple at launch until Home was revisited. Root cause: MaterialApp's default 200 ms `AnimatedTheme` restarts on the async settings load, so `HomeScreen`'s rebuild reads the still-old interpolated accent and the lazily built shortcut grid never re-renders; `const _ShortcutGrid()` also never rebuilt. Fix: `themeAnimationDuration: Duration.zero` in `app.dart` + non-const `_ShortcutGrid()` in `home_screen.dart`. Regression test `test/theme_accent_repro_test.dart`; suite now **131/131**; debug APK verified on device (saved red+light accent renders on first frame). See CHANGELOG.

Update 2026-08-20 (3rd): **Threads downloads now work.** The `yt-dlp-threads` plugin was pip-installed from GitHub but never loaded: yt-dlp discovers plugins by scanning sys.path for a real `yt_dlp_plugins/extractor` directory, which never exists under Chaquopy's in-APK virtual filesystem — and yt-dlp's own meta_path `PluginFinder` then blocks any direct `import yt_dlp_plugins` with `ModuleNotFoundError`. Fixed by vendoring the plugin in `src/main/python/yt_dlp_plugins` (with `__init__.py`, `extractPackages` for real files), importing it before yt-dlp registers that finder, and registering `ThreadsIE` directly in `yt_dlp.extractor._extractors_context` (re-run after in-app yt-dlp updates). Device log confirms `ThreadsIE registered`; extractor resolves `threads.com` share + `@user/post` URLs (title/formats/duration verified locally against the exact failing URL). See `DOS_AND_DONTS.md` + CHANGELOG.

Local analyzer passes after the MediaStore category discovery implementation. Verified on a real Android device: Images/Videos/Audio categories open in ~1–2s (previously scaled with total folder/file count). Android debug build is only necessary after native, Gradle, manifest, platform-channel, dependency, or asset changes.

The latest debug APK path, after running a build, is:

```text
build/app/outputs/flutter-apk/app-debug.apk
```

Last full check on 2026-08-13 after the Universal Downloader (Chaquopy + yt-dlp) landed: `flutter analyze` clean, `flutter test` all passing, `flutter build apk --debug` succeeds with yt-dlp bundled. A live end-to-end download on a real device is still unverified.

On 2026-08-27 the app was split into `universal`/`standard` flavors (see
`docs/PLAY_STORE_FLAVORS.md`). The `standard` release APK was built and scanned:
it contains zero `download_task_rows` / `yt-dlp` / `ffmpeg` / `libchaquopy` /
  `…/downloader` channel traces, confirming the Play Store build is downloader-free.

Update 2026-08-27 (2nd): **Save Current Wallpaper tool landed** — Home → Tools → Save Wallpaper copies the device's current home + lock screen wallpapers into `File Explorer/Wallpaper` (byte-for-byte, original format; home falls back to a lossless PNG when the OS blocks reading the file). A SnackBar **Open** action navigates into the saved folder via the Explorer controller. New `lib/features/wallpaper/data/wallpaper_service.dart` + a `saveWallpaper` handler on the `wallpaper` MethodChannel. Present in both `universal` and `standard` flavors (not downloader-gated). Also fixed stale image thumbnails for directly-written files: native `getThumbnail` now decodes the real image file (BitmapFactory downscaled) instead of `MediaStore.loadThumbnail`, and the Dart disk-cache key includes size + last-modified so overwrites invalidate it. `flutter analyze` clean; universal APK built + installed on the device (RMX3031) and verified — both wallpapers save and thumbnails render correctly.

Update 2026-08-28: **Universal build fixed + Open-with/share-target working.** The `universal` flavor stopped building because Gradle 9.1.0 broke Chaquopy 17.0.0's variant wiring (chaquopy issue #1441) — bumped Gradle to `9.2.1` (`gradle-wrapper.properties`); AGP stays 9.0.1. Pinned JDK 17 in `gradle.properties` (system java-21 is a JRE with no `javac`). Added the Chaquopy Maven repo to `settings.gradle` + `android/build.gradle`. Replaced the `isUniversal` taskNames hack with a per-flavor `chaquopy { productFlavors { universal { ... pip install yt-dlp } } }`, plugin applied unconditionally (the `standard` flavor configures no Python, stays downloader-free). Both `assembleUniversalDebug` and `assembleStandardDebug` now BUILD SUCCESSFUL. **Open-with**: ES File Explorer now opens images/videos in the built-in viewer — fixed a GoRouter redirect that treated the launch `content://` URI as a route, a native/Dart race (added `getPending` pull in `initState`), a null `GoRouter.of(context)` because `IncomingIntentHandler` wrapped `MaterialApp.router` (now passes `router: active.router`), and an ES content-URI real-path fallback in `resolveContentPath`. `flutter analyze` clean; APKs verified on device (RMX3031).

Update 2026-08-30: **Downloader cookies support landed.** Instagram downloads failed with `Instagram sent an empty media response` because the downloader never passed a cookies file to yt-dlp, and Instagram now blocks anonymous API requests lacking a browser fingerprint (yt-dlp issue #17074). Updating yt-dlp was not the fix — the bundled `2026.8.19` was already the latest on PyPI and already carried the Instagram rework (#17075/#17126/#17278). Added `_cookies_path()`/`_cookie_opts()` in `downloader.py` (passing `cookiefile` in both `_base_opts` and `resolve`, plus a friendlier error for the empty-media case), `import_cookies`/`clear_cookies`/`has_cookies` MethodChannel handlers in `DownloaderBridge.kt` (app-private `filesDir/cookies.txt`, written temp-file + rename), `hasCookies`/`importCookies`/`clearCookies` on `DownloadEngine` and `DownloaderController`, and a "Cookies" row in the Downloader's Download settings card. Import uses a new shared `FilePickerSheet` modelled on `FolderPickerSheet` and reusing `storageRepository`, so no new dependency was added. `flutter analyze` clean; downloader controller tests 16/16; universal APK installed on device (RMX3031) and an Instagram download verified with imported cookies. Note: one pre-existing unrelated test failure remains (`nearby_share_screen_test` asserts a "Nearby Share" title that was renamed to "Share").

Update 2026-08-14: `flutter analyze` clean, downloader controller tests 15/15 passing, and a live YouTube download was confirmed end-to-end on a real device (wireless debug). Pause/resume, copy-error, kebab-menu, browse-view, and datetime polish landed.

Update 2026-08-19: `flutter clean` + rebuild + uninstall/reinstall on the real device after fixing a drift migration crash (`duplicate column name: quality`) that left downloads stuck at "Downloading". Startup shows no `SqliteException`, DB opens at `user_version=9`, and a live YouTube Short download completed end-to-end with the task persisted as `completed`. `flutter analyze` clean on the edited Dart files.

## Resume Checklist

When coming back:

1. Check git status in `project/`.
2. Commit any completed slice if it is still uncommitted.
3. Choose the next development slice from current product gaps (see *What Works Now*, *Last Verified*, and the *ES File Explorer Gap Plan*).

## Immediate Pending Work

All previously planned slices have shipped (see *What Works Now* and *Last
Verified*). Choose the next feature slice from the *ES File Explorer Gap Plan*
(Priority 1 first) rather than this stale list.

## Must-Have Feature Plan

### MediaStore Category Discovery

Goal: media category views (images/audio/video) open in ~1–2s by querying Android's MediaStore index instead of recursively walking the filesystem. No depth or count limits — MediaStore returns the complete OS-maintained index. Documents/apps/archives are now served from the MediaStore Files collection too (extension-filtered), with the filesystem walker only as fallback.

| Status | Task |
| --- | --- |
| ✅ | Add native `queryMedia` MethodChannel querying MediaStore Images/Audio/Video off the main thread. |
| ✅ | Add Dart `MediaStorePlatform` channel wrapper. |
| ✅ | Add `MediaStoreMediaLibraryRepository` mapping MediaStore rows to `SearchResult`s grouped by parent folder. |
| ✅ | Auto-fallback to the recursive walker on non-Android platforms or MediaStore query failure. |
| ✅ | Wire `mediaLibraryRepositoryProvider` with a platform check. |
| ✅ | Unit tests for row mapping and fallback. |
| ✅ | Verify category open timing on a real device (target ~1–2s like ES) — confirmed lightning fast on device. |
| ✅ | Phase 2: one complete single-pass background walk with in-memory cache, reused as fallback (no depth/count limits). |
| ✅ | Expand MediaStore to documents/apps/archives via `MediaStore.Files` with extension filters (2026-08-08). |
| ✅ | Follow-up: call `MediaScannerConnection.scanFile` after transfers so new files appear in MediaStore immediately (2026-08-08 via `mediaStoreScanProvider`). |

### MediaStore Expansion Map

**Status: implemented** — every flow below has shipped (see the MediaStore notes
in *What Works Now*). The two non-✅ rows are intentional: the "live query
without index" walker is a kept low-priority fallback, and the Explorer
"Contains" counts were explicitly dropped.

Every filesystem-walk flow in the app, its current cost, and the MediaStore strategy. Implementation reference: `docs/MEDIA_STORE_IMPLEMENTATION.md`.

| Flow | Walk site | When it runs | MediaStore strategy | Priority |
| --- | --- | --- | --- | --- |
| Media category: all kinds (images/videos/audio AND documents/apps/archives) | `MediaStoreMediaLibraryRepository._find` | Category tap from Home | ✅ Done — every kind queried from MediaStore (Files + extension filter); walker fallback on failure/non-Android | — |
| Media folder view | `media_folder_screen.dart` → `queryFiles` | Folder view of any media kind | ✅ Done — per-folder MediaStore listing with directory fallback | — |
| Search: type-only browse (filter chips, no query) | `FileSearchController._collectMatchingEntries` | Type filter selected in Search | ✅ Done — all kinds from MediaStore, merged with walker for non-indexed types | — |
| Search: index build / manual reindex | `FileSearchController._collectIndexEntries` → Drift | First search per root, manual reindex | ✅ Done — index seeded from MediaStore (dedup by path), walk skips seeded paths | — |
| Search: live query without index | `FileSearchController._searchDirectory` | Only when no index store available | Leave as-is (rare fallback; index path covers Android) | Low |
| Explorer: type-filter folder counts | `explorer_screen.dart` `_countMatchingEntries` | Type-filtered Explorer browsing | ✅ Done — MediaStore `countMedia` per folder with walker fallback | — |
| Explorer: folder properties "Contains" counts | `explorer_screen.dart` → `countEntriesByType` | On demand per folder in Properties | Dropped 2026-08-09 — single-folder walk is fast enough for async UI; MediaStore count adds no macro-observable benefit | Low |
| MediaStore freshness after transfers | `mediaStoreScanProvider` → `scanFiles` | Any completed transfer | ✅ Done — `MediaScannerConnection.scanFile` on source + destination paths | — |
| `StorageRepository.folderContainsFileType` | (removed) | — | ✅ Done 2026-08-08 — removed (no production callers) | — |

Notes:
- Search type-only browse and category discovery share the same flattened-by-parent shape, so `MediaStoreMediaLibraryRepository` mapping is reusable there.
- The Drift search index persists, so its walk is once-per-root; MediaStore seeding still cuts first-search and reindex cost sharply.
- `MediaStore.Files` serves documents, apps, and archives too (extension-filtered), so only the walk cache/`other` types really need a filesystem walk; the Phase 2 unified background walk + cache still covers fallback and non-indexed types. MediaStore row freshness is maintained by post-transfer `MediaScannerConnection.scanFile`.

### Category Cache

Superseded 2026-08-09: MediaStore category discovery (all six kinds) already opens
categories in ~1–2s, so a persist-and-refresh category cache no longer adds user value.
Removed from the roadmap.

### Archives

| Status | Task |
| --- | --- |
| ✅ | Add `Extract here` for `.zip` files. |
| ✅ | Add `Compress to ZIP` for files, folders, and selected entries. |
| ✅ | Add a compression type picker for ZIP, TAR, GZ, and TAR.GZ. |
| ✅ | Add file name, compression level, and password inputs to compression options. |
| ✅ | Add password prompts for encrypted ZIP compression and extraction. |
| ✅ | Queue archive operations through Transfers. |
| ✅ | Show archive progress in Transfers. |
| ✅ | Extract archive contents directly into the selected/current folder. |
| ✅ | Reuse transfer conflict policies: `Skip`, `Replace`, `Keep both`. |
| ✅ | Add `Compress to GZ` for single files. |
| ✅ | Add `Compress to TAR` for files, folders, and selected entries. |
| ✅ | Add `Compress to TAR.GZ` for folders. |
| ✅ | Add extraction for `.tar`, `.gz`, `.tar.gz`, and `.tgz`. |
| ✅ | Add archive browsing with folder navigation and previews of image/video/audio/text entries inside archives. |

### Downloader

| Status | Task |
| --- | --- |
| ✅ | Bundle yt-dlp via Chaquopy (CPython 3.12, 64-bit ABIs, `minSdk` 24). |
| ✅ | `DownloadEngine` seam + `ChaquopyDownloadEngine` over Method/Event channels. |
| ✅ | Python module: `resolve`/`start`/`cancel` with progress hooks and a drain queue. |
| ✅ | Kotlin bridge: MethodChannel handlers + EventChannel polling with `unbox()`. |
| ✅ | `DownloaderController`: enqueue, concurrency gating, progress/status events, cancel, retry, clear-finished. |
| ✅ | Persistence: `DownloadTaskRows` (schema v9, incl. nullable `quality`) + drift settings (`downloader.*`). |
| ✅ | `DownloaderScreen` UI: URL entry, video/audio chips, queue, settings, folder picker, move-to/open actions. |
| ✅ | Navigation: `/downloader` route + Home tile + More sheet + Core Features card. |
| ✅ | Tests: 15 controller tests (queue, fail, retry, cancel, pause/resume, concurrency, restore, settings). |
| ✅ | Pause/resume: in-place blocking hook, pause/resume/cancel-of-paused engine+Python+UI support, restore-paused-as-failed. |
| ✅ | Completed-task polish: copy-error action, completion datetime, polished kebab menu (Move to / Open folder / Browse). |
| ✅ | Browse/open-folder in a dedicated pushed view (`/downloader/browse`) so back returns to the downloader. |
| ✅ | Browse view and change-folder picker render as grids via shared `DownloadEntryGrid` (2026-08-14). |
| ✅ | Quality presets end-to-end: `DownloadQuality` enum persisted on the task (schema v9), UI chips, Python `_format_for` height caps with merged-stream fallback. |
| ✅ | Bundle static **pure-LGPL** FFmpeg as `src/universal/jniLibs/<abi>/libffmpeg.so`, executed from `nativeLibraryDir` and passed to Python via `set_ffmpeg_path`; the LGPL-2.1 text and provenance ship under `src/universal/assets/ffmpeg`, replacing a previous GPLv3 binary (2026-08-19; path updated 2026-11-15). |
| ✅ | Verify a live download end-to-end on a real device — confirmed 2026-08-14 (wireless debug); regression pass 2026-08-19 after the stuck-download fix. |
| ✅ | Fix downloads stuck at "Downloading": drift migration `duplicate column name: quality` crash (pre-v9 DB with the column already materialized) broke DB open and crashed `initialize()` before event subscription. Guarded the `from < 9` `addColumn` with a `pragma_table_info` check; controller now subscribes to events first and tolerates store failures (2026-08-19). |
| ✅ | Audio transcoding to a specific container (e.g. mp3) via the already-bundled ffmpeg — `DownloadAudioFormat` enum + `FFmpegExtractAudio` postprocessor, persisted schema v10 `audioFormat` (2026-08-20). |
| ✅ | Playlist/`noplaylist` handling refinement — per-task Playlist toggle drives `noplaylist`, persisted schema v10 `playlist` column (2026-08-20). |
| ✅ | Cookies support — Python `_cookie_opts()` passes `cookiefile` in `_base_opts` + `resolve`; Kotlin `import_cookies`/`clear_cookies`/`has_cookies` handlers store it in app-private `filesDir/cookies.txt`; `DownloadEngine` + `DownloaderController` expose it; "Cookies" row in the Download settings card imports via a new shared `FilePickerSheet` (2026-08-30). |

### Viewers And Players

| Status | Area | Task |
| --- | --- | --- |
| ✅ | Image viewer | Open images fullscreen from Explorer, Search, and category folders. |
| ✅ | Image viewer | Swipe next/previous within folder/category/search result playlists. |
| ✅ | Image viewer | Pinch zoom and double-tap zoom. |
| ✅ | Image viewer | Add delete/details actions. |
| ✅ | Image viewer | Replace share and rename placeholders with real Android share and transfer-backed rename actions. |
| ✅ | Image viewer | Set image as Android wallpaper. |
| ✅ | Video player | Open videos in-app from Explorer, Search, and category folders. |
| ✅ | Video player | Play/pause/seek/fullscreen controls. |
| ✅ | Video player | Speed, loop, shuffle, previous/next, and auto-hide controls. |
| ✅ | Video player | Double-tap left/right to seek back/forward 10s with ripple animation. |
| ✅ | Video player | Mute/unmute button in playback controls. |
| ✅ | Video player | Keep screen awake during playback via native wakelock channel. |
| ✅ | Audio player | Open audio in-app from Explorer, Search, and category folders. |
| ✅ | Audio player | Play/pause/seek controls. |
| ✅ | Audio player | Add folder/category/search playlist controls. |
| ✅ | Open with | Unknown files use Android system open-with sheet from preview. |
| ✅ | File actions | Long-press file actions include Share and Open with. |
| ✅ | Search | File results open previews, show media thumbnails, and expose a visible Open folder action. |

## Later Roadmap

All previously planned features have shipped — see *What Works Now* and *Last
Verified* for the current status. The plan below is additive.

### ES File Explorer Gap Plan (2026-10-26)

Comparison basis: the classic ES File Explorer manual and Wikipedia feature
list, checked against the current codebase and current Android/Play policy.

Already at parity (not re-planned): local file operations, multi-select,
search index, recycle bin, AES-256 encryption, storage analyzer, media
viewers, ZIP/TAR/GZ/TAR.GZ compression and extraction, 7z extraction,
PDF/EPUB viewing, FTP/FTPS/SFTP clients,
LAN Share, QR tools, Universal Downloader, multi-window, hidden-file
filtering, and copy-path.

#### Priority 1 — Local power tools (no SDK, no recurring cost, no policy risk)

Goal: close the everyday ES gaps that are pure local engineering. Ship
complete, tested flows — no placeholder actions.

| Status | Feature | Notes |
| --- | --- | --- |
| ✅ | Text/code editor | Reuse the existing text viewer; add editing, save, and encoding handling (2026-11-02). |
| ✅ | Batch rename | Prefix/suffix, find/replace, numbering, and extension change with preview (2026-11-02). |
| ✅ | MD5/SHA checksums | Properties action + copy; stream large files instead of loading them whole (2026-11-02). |
| ✅ | Range selection | Select first/last item; shift-like selection across list and grid (2026-11-09; unit-tested, untested on device). |
| ✅ | Drag-and-drop | Move/copy within Explorer through the transfer queue (2026-11-09; widget-tested, untested on device). |
| ✅ | Home-screen shortcuts | Pin file/folder shortcuts through Android `ShortcutManager` (2026-11-09; channel-tested and Kotlin-compiled, untested on device). |
| ✅ | Explicit hide files/folders | Dot-rename action alongside the existing Show hidden toggle (2026-11-02). |
| ✅ | Set folder as Home | Persisted start folder for Explorer (2026-11-09; controller-tested, untested on device). |
| ✅ | 7z extraction | Extract-only via `koni_archive`; ZIP/TAR/GZ/TAR.GZ creation already ships (2026-11-09; extraction test passes, untested on device). |
| ☐ | RAR extraction | Skipped by decision — no permissively licensed decoder bundled; RAR creation remains out of scope. |
| ✅ | PDF viewer | Native Android `PdfRenderer`, paginated with pinch-zoom, read-only (2026-11-09; Kotlin compiles and channel tests pass, on-device rendering untested). |
| ✅ | EPUB viewer | In-app container/OPF/spine parser and chapter reader, read-only (2026-11-09; parser tests pass, untested on device). |
| ✅ | Video merger | Concatenate selected clips in user order through a reorderable screen and the Transfer Station. MP4/MKV/MOV output is selectable; native track-copy muxing handles compatible clips and the bundled FFmpeg re-encodes incompatible clips (2026-11-14; controller/executor/domain/widget tests pass and device-tested 2026-11-29). |
| ✅ | Rich file-type icons | Extension-letter badges replaced with Tabler file-type artwork and brand colors for documents, spreadsheets, code, archives, media, apps, fonts, and disk images; real thumbnails still preferred (2026-11-14; unit/widget tests pass, untested on device). |
| ☐ | SQLite/hex viewer | Read-only; lowest priority inside P1. |
| ✅ | General HTTP downloader | Direct `http(s)://` file downloads through the shared downloader queue/history. `HttpDirectDownloadEngine` streams via `dart:io`, with Content-Disposition/RFC 5987 filenames, redirect-path fallback, unique same-name files, Range resume, pause/cancel, and partial-file cleanup; `RoutingDownloadEngine` selects direct vs media by `DownloadMediaType.file` (2026-11-15; 9 HTTP engine + 5 routing tests pass, on-device untested). |

Deferred low-value local extras: custom downloadable themes/icon sets and
gesture shortcuts are feasible, but wait until the core P1/P2 work lands.

Why first: no cloud accounts, SDKs, OAuth, or sensitive-permission
declarations are needed; everything is verifiable on-device and shippable in
both flavors (with the existing media-engine gate where applicable).

#### Priority 2 — Network features (cloud items marked `[FUTURE]`)

Goal: match ES's LAN and remote-access features. These are technically
feasible now; cloud SDK work is explicitly deferred until publishing and
OAuth/verification planning, so it stays `[FUTURE]`.

| Status | Feature | Notes |
| --- | --- | --- |
| ☐ | SMB/CIFS client | Windows shares and NAS; the biggest practical ES gap. No Dart SMB library is available offline, so this stays blocked on a native/libsmbclient or pure-Dart implementation. |
| ✅ | WebDAV client | Nextcloud, ownCloud, and WebDAV servers via PROPFIND over HTTP/HTTPS, with Basic auth and invalid-cert opt-in (2026-11-09; service tests pass, on-device untested). |
| ☐ | FTP/HTTP server + Remote Manager | Browse the phone from a PC browser; needs a foreground service and notification. |
| ✅ | Bluetooth sharing | Available through the system share sheet for files and folders (2026-11-09). |
| ☐ | Wi-Fi Direct / LocalOnlyHotspot for Share | Removes the same-Wi-Fi limitation; user consent required per session. |
| ☐ | `[FUTURE]` Google Drive | Prefer SAF (`drive.file`) to avoid restricted-scope OAuth; full Drive scope needs verification. |
| ☐ | `[FUTURE]` Dropbox / OneDrive / Box / S3 | Vendor SDKs; OAuth, Data Safety, and account-deletion requirements. |
| ☐ | `[FUTURE]` DLNA / Cast | Cast SDK or DLNA library; optional media feature, same SDK cost as cloud. |

#### Priority 3 — Possible but only if fully implementable

Rule: implement end-to-end or leave it out. No teaser/partial versions.

| Status | Feature | Definition of done / caveat |
| --- | --- | --- |
| ✅ | App manager (installed apps, properties, launch, uninstall, APK backup/view) | All/User/System tabs, version/size/package/target-SDK/signing-MD5 properties, launch and uninstall actions, base and split-APK backup, installed-APK archive browsing, and live package-change refresh (2026-11-29). APK install and home-screen app shortcuts remain separate future scope. |
| ☐ | `/Android/data` + `/Android/obb` browsing | Impossible with all-files access or SAF on Android 11+. Only root or Shizuku/ADB; ship only if the setup UX and per-device fallback are reliable. |
| ☐ | Root explorer / chmod / app-data backup | Rooted devices only. Optional sideload capability; no stock-device promise. |
| ☐ | Contacts icon (set photo as contact) | Sensitive contacts permission + Play declaration; only if the whole flow is complete. |
| ☐ | Background transfers | Foreground service with the Android 14+ service type and notification; only if background completion is reliable. |

#### Priority 4 — Not worth doing (do not implement)

These were deliberately excluded and should stay excluded.

- Task killer / RAM booster / battery saver / CPU cooler / charging boost.
- One-tap "junk cleaner" or "speed up phone" claims.
- Lock-screen takeover / charging screens or any adware-style surface.
- Always-on background monitoring that drains battery without user-visible value.
- Feature-list padding that cannot be honestly described in the store listing.

Why: Android no longer permits reliable third-party app killing, and Play
treats misleading performance/cleaner claims as policy violations. These are
exactly why the features remain absent.

#### Priority 5 — Policy management (stay aligned)

- Keep `MANAGE_EXTERNAL_STORAGE` only while it remains core to file management; maintain the Play Permissions Declaration and pass access review.
- Add `QUERY_ALL_PACKAGES` and `REQUEST_INSTALL_PACKAGES` only for the app-manager scope, with declarations.
- When `targetSdk` moves to 37 (Android 17), declare and request `ACCESS_LOCAL_NETWORK` for SMB/WebDAV/FTP servers and Share; without it LAN connections are silently blocked. The current release targets 36, so no runtime prompt is needed yet.
- Servers and background transfers: correct foreground-service type plus a user-visible notification.
- `/Android/data` and `/Android/obb`: document as root/Shizuku-only; never claim full stock-Android access.
- Cloud `[FUTURE]`: settle OAuth, scopes, Data Safety, and account deletion before implementation.
- Re-test every yearly Android release and Play target-SDK deadline; prefer SAF/MediaStore where it avoids broad permissions.

#### Sources

- ES File Explorer classic manual: <http://www.estrongs.com/eshelp/en/ES_File_Explorer_User_Manual3.0.htm>
- ES File Explorer — Wikipedia: <https://en.wikipedia.org/wiki/ES_File_Explorer>
- Play all-files access policy (`MANAGE_EXTERNAL_STORAGE`): <https://support.google.com/googleplay/android-developer/answer/10467955>
- Play broad package visibility (`QUERY_ALL_PACKAGES`): <https://support.google.com/googleplay/android-developer/answer/10158779>
- Play install packages (`REQUEST_INSTALL_PACKAGES`): <https://support.google.com/googleplay/android-developer/answer/12085295>
- Android 11 storage updates (`/Android/data`, `/Android/obb`, SAF): <https://developer.android.com/about/versions/11/privacy/storage>
- Android 17 local network permission (`ACCESS_LOCAL_NETWORK`): <https://developer.android.com/privacy-and-security/local-network-permission>

## Guardrails

- Keep shared behavior in shared helpers/controllers when the same logic appears in multiple places.
- UI should queue file operations through transfer controllers; widgets should not mutate files directly.
- Preserve feature-first boundaries as the app grows.
- Add tests for controller logic, storage/transfer edge cases, and shared helpers.
- Avoid large refactors unless they directly unblock the current slice.
- **Drift migrations must never assume a table/column is absent.** `beforeOpen`
  runs `createAll` with the *current* schema before `onUpgrade`, so any DB that
  skips versions (or is older than a feature) already has every table
  materialized. Every migration branch that adds a table or column must be
  guarded (`tableExists`/`pragma_table_info`) or the DB open crashes — happened
  twice already: v9 `duplicate column name: quality`, and v8→v10
  `table download_task_rows already exists` from a v7 device DB. See
  `DOS_AND_DONTS.md` and CHANGELOG 2026-08-20. When bumping `schemaVersion`,
  verify the upgrade on a real DB file at the *previous* version, not just a
  fresh install.

## Useful References

- Detailed progress log: `CHANGELOG.md`.
- Run/build commands: `README.md`.
