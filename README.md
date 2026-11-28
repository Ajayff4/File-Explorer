# File Explorer

> A Flutter file manager built with a **feature-first architecture**.

[![Platform: Android](https://img.shields.io/badge/platform-Android-3ddc84)](#run-on-android)
[![Framework: Flutter](https://img.shields.io/badge/framework-Flutter-02569b)](https://flutter.dev)
[![Language: Dart](https://img.shields.io/badge/language-Dart-0175C2)](#requirements)

**Package/application ID:** `com.ajayff4.fileexplorer`

---

## Current Status

A usable file-manager vertical slice with native Android integration. Almost every
feature below works end to end on a real device over wireless ADB.

### 🧭 Platform & Shell

- ✅ Mobile app shell with bottom navigation routing between screens.
- ✅ Feature-first `lib/features/*` architecture.
- ✅ Android storage permissions: legacy read/write, Android 13 media reads, Android 11+ all-files access.
- ✅ Predictive back gesture (`android:enableOnBackInvokedCallback`).

### 🏠 Home Dashboard

- ✅ Storage summary, category shortcuts, recent files, favorites, Recents entry.
- ✅ Live category counts on shortcuts (MediaStore-backed).
- ✅ Media library entry points via `AppRoutes.media`.
- ✅ Core Features listing page with expand/collapse cards.

### 📂 Explorer

- ✅ Live local/Android browsing where permissions allow.
- ✅ List/grid toggle, breadcrumbs (synthetic `/`, `storage`, `emulated` roots
  hidden — the trail starts at the volume), storage selector, refresh, folder
  navigation.
- ✅ Sorting — Name (A–Z / Z–A), Modified, Size, Type.
- ✅ Multi-select action sheet (sort props…) with type filter, share, delete, rename, copy/move.
- ✅ Range selection (select-to-item, first/last, shift-click) across list and grid.
- ✅ Drag-and-drop copy/move within Explorer, queued through the Transfer Station (Ctrl at drop = copy).
- ✅ Pin files/folders to the home screen via Android `ShortcutManager` (Android 8+).
- ✅ Set the current folder as the Home/startup folder (clearable in Settings).
- ✅ Batch rename — find/replace, prefix, suffix, numbering (start/step/padding), preserve extension, and a live preview with validation errors.
- ✅ Hide/unhide any file or folder via a dot-prefix rename; pairs with the Show hidden files setting.
- ✅ "New Folder" / "New File" actions — blank files accept any extension, with quick text/code presets (`.txt`, `.md`, `.tsx`, `.py`, `.json`, …).
- ✅ Properties panel with folder-size computation + multi-select summary, plus streamed MD5/SHA-1/SHA-256/SHA-512 checksums with copy.
- ✅ Type-filter folder listings via MediaStore `countMedia`, walker fallback.
- ✅ Progressive loading — no fake storage in production.

### 🖼️ Media Libraries

- ✅ 6 categories: Images, Videos, Audio, Documents, Apps, Archives.
- ✅ MediaStore-backed discovery — Images/Videos/Audio open in ~1–2s.
- ✅ Docs/Apps/Archives served from MediaStore.Files + per-folder `queryFiles`.
- ✅ Folder view grouped by parent folder with per-folder counts.
- ✅ Grid + list toggle, sort via `...` menu (Name/Modified/Size/Type).
- ✅ Hybrid thumbnail caching — native MediaStore thumbnail first, persistent disk cache, decode fallback; APK icon extraction and rich file-type artwork.
- ✅ Rich file-type artwork (Tabler glyphs + brand colors) for documents, spreadsheets, presentations, code/languages, archives, media, apps, fonts, and disk images; real thumbnails and folder icons are preserved.
- ✅ Shared `FileEntryListTile` + formatting helpers.

### 📊 Storage Analyzer

- ✅ Home → Tools → Analyzer scans a volume on an isolate and reports total,
  per-category, and per-folder usage.
- ✅ Animated donut chart (centered, with the size/percent legend spanning the
  full card width) plus a per-category glowing **usage bar**; largest folders
  and largest files (both tap → containing folder in Explorer).
- ✅ Skips inaccessible directories (`/Android/data`) instead of aborting the scan.

### 🎬 Viewers & Players

- ✅ In-app preview for images, video, audio (Explorer + within ZIPs).
- ✅ Images: pinch/double-tap zoom, rotate, swipe, share, details, delete, rename, wallpaper.
- ✅ Video: auto-hiding controls, landscape, 10‑s double-tap seeking, speed, loop, shuffle, mute, wakelock.
- ✅ Audio: live spectrum graph (native FFT where the ROM allows, beat-synced
  fallback otherwise), seek, speed, volume, mute, loop, shuffle, prev/next, details.
- ✅ Built-in text viewer/editor (`.txt`, `.md`, `.json`, `.py`, `.dart`, …) — selectable, wrap, font size; edit and save in place with an unsaved-change guard and UTF-8/Latin-1/UTF-16 LE/BE encoding (BOM preserved).
- ✅ Built-in PDF viewer — native `PdfRenderer`, paginated, pinch-zoom, read-only.
- ✅ Built-in EPUB reader — metadata, spine order, chapter navigation, selectable text; read-only.
- ✅ `Open with` system chooser; `Open as` to force Text/Image/Video/Audio.

### 🗜️ Archives

- ✅ In-app `.zip` browsing, folder viewer, back/refresh, breadcrumbs.
- ✅ Rich file-type artwork + human-readable sizes; `Open with` via system chooser.
- ✅ "Extract here" workflow for ZIP/TAR/GZ/TAR.GZ and extract-only `.7z` (RAR not supported).

### 🔁 Transfers

- ✅ Copy/move/rename/delete queue with `Paste here` picker.
- ✅ Conflict choices: `Skip`, `Replace`, `Keep both`.
- ✅ Persistent queue/history via Drift.
- ✅ Video merger — select two or more videos, reorder clips, choose the output folder/name, and queue the merge. Compatible clips are concatenated losslessly via native `MediaExtractor`/`MediaMuxer` in both flavors; the `universal` flavor also re-encodes mismatched clips with the FFmpeg that ships in its media bundle (`standard` has no FFmpeg, so it keeps the lossless path only).
- ✅ Post-transfer MediaStore rescan so new files appear, moved sources update.

### 🗑️ Recycle Bin

- ✅ Deletes move files/folders into a hidden `.recycle_bin` at the volume root
  (JSON sidecars) instead of erasing them.
- ✅ Restore (parent dir recreated, collision rename), delete permanently, empty trash.
- ✅ Multi-select, select-all, bulk restore/delete, and list/grid view toggle.

### 🔒 Encryption

- ✅ AES-256-GCM (PBKDF2-HMAC-SHA256) `.ff4` containers.
- ✅ Encrypt/decrypt single files, folders (recursive), and multi-selects in place.
- ✅ Optional file-name hiding (random id) with name/type recovery on decrypt.
- ✅ `Encryptor` tool listing all `.ff4` files flat (list/grid, select-all, bulk decrypt).
- ✅ Encrypt/decrypt run through the Transfer Station as queueable tasks with progress.

### ⬇️ Downloader

**Direct downloads (both flavors)**

- ✅ Paste any `http://` or `https://` file link and save it into the chosen folder.
- ✅ Queue with live progress/speed, retry, pause/resume (HTTP Range), cancel, and a concurrent-download limit.
- ✅ Filenames from `Content-Disposition` (including RFC 5987), redirect paths, or the URL; concurrent same-name downloads get unique names.
- ✅ Persistent history and download settings via Drift.
- ✅ Finished files expose Move-to (transfer-backed), Open folder, and Browse.

**Media downloads (`universal` only)**

- ✅ Paste a YouTube/Instagram/Twitter/other media link and download as video or audio.
- ✅ yt-dlp bundled into the APK via Chaquopy (CPython 3.12, 64-bit ABIs).
- ✅ Static pure-LGPL FFmpeg ships as `jniLibs/<abi>/libffmpeg.so` and executes from `nativeLibraryDir` (Android 10+ blocks `exec()` in the writable app home); used for video+audio merging and the video merger's re-encode fallback.
- ✅ Quality presets, audio format, playlists, and media metadata resolution.
- ✅ Cookies import for login-walled sites (e.g. Instagram) — import a Netscape
  `cookies.txt` in the Download settings card; it is stored app-private and
  passed to yt-dlp. Sites that need a login session must be re-exported when
  the session goes stale.
- See `docs/DOWNLOADER.md` for the architecture.
- ⚠️ **Flavor gated:** the media engine is built only into `universal`. The
  `standard` (Google Play) build keeps the direct HTTP downloader but omits the
  media engine entirely — no `yt-dlp`/Python/`ffmpeg`/libchaquopy and no
  `…/downloader` channel; the Media mode, cookies, and engine-update UI are
  hidden. See [Build commands](#-build-commands).

### 🔳 QR Scanner & Generator

- ✅ Live camera scan (QR-only, torch, permission recovery) with copy / open-URL /
  scan-again sheet.
- ✅ Gallery image scan and a Drift-persisted history (scan + generate, per-item
  delete, clear-all, tap-to-copy/open).
- ✅ Generate customizable QR PNGs: solid or gradient colors (direction
  selectable), transparent background, Square / Rounded / **Dots** (default)
  module styles, and a center logo with auto High error correction.
- ✅ Download generates into the public **Downloads/QRCodes** folder (MediaStore)
   with an Open action; collapsible color pickers with a custom HSV color dialog.

### 🖼️ Save Current Wallpaper

- ✅ **Home → Tools → Save Wallpaper** copies the device's current **home** and
  **lock** screen wallpapers into `File Explorer/Wallpaper`.
- ✅ **Quality preserved** — the real wallpaper files are copied **byte-for-byte**
  (original format, no re-encode); the home screen falls back to a **lossless PNG**
  when the OS blocks reading the file.
- ✅ Shows a SnackBar with an **Open** action that jumps straight into the saved
  folder in Explorer.
- ✅ Available in both `universal` and `standard` flavors (not downloader-gated).

### 🪟 Multi-window

- ✅ Open multiple independent windows, each keeping its own folder, view mode, and back stack.
- ✅ Switch via the **Windows** nav destination, which opens a live-thumbnail switcher (tap a thumbnail to switch, `×` to close, FAB to open a new window).
- ✅ Switcher is a live-thumbnail grid (snapshots of each window) styled with frosted glass surfaces; tap to switch, `×` to close, glow CTA to open a new window at the current location.
- ✅ Swapping windows plays a directional slide animation (new window enters from the right going forward, from the left going back).
- ✅ Settings and theme are shared across windows; per-window Explorer state is isolated.

### 💠 Glassmorphism design

- ✅ Frosted-glass surfaces app-wide (blurred panels, blur-free list/grid tiles, frosted nav) over an accent-derived ambient backdrop.
- ✅ 3D thick-glass cues: edge-light rims, specular streaks, smoky fills, accent glow on selected surfaces.
- ✅ Glowing kind-colored icon chips on rows, gradient glow CTAs, glowing nav pill, luminous analyzer rings.
- ✅ Gradient meter bars, glass sliders/buttons, brightness-aware nav labels.

### 🔎 Search

- ✅ Scope (folder/storage), type filters, type-only discovery.
- ✅ Persisted index (Drift), reindex, auto-invalidation on transfers.
- ✅ MediaStore-backed type browse + index seeding.
- ✅ Background pre-warm on permission; post-invalidation re-warm.

### 💾 Persistence & Settings

- ✅ Persistent favorites, recents, transfer queue/history.
- ✅ Settings screen (Explorer, Transfers, Search toggles).
- ✅ History backup — auto-snapshots all history into hidden **File Explorer/.history** (survives uninstall; restores automatically on reinstall, manual Back up now in Settings; delete the folder for a fresh start).
- ✅ Drift + build_runner codegen.

- ✅ Share — direct device-to-device transfer on the same network (ShareIt/Xender style): pick files from Explorer, auto-discover peers over the LAN, and receive into a shared **File Explorer/Share** folder.
  - ⚠️ **Known limitation:** both phones must already be on the **same Wi-Fi** (or one phone's hotspot). Unlike ShareIt/Xender, the app does **not** yet create its own hotspot and auto-join the other device — if the two phones aren't on the same network, discovery silently finds nothing. The UI shows a "connect both phones to the same Wi-Fi" hint.
  - 🔜 **Planned (Phase 2):** Wi-Fi Direct / automatic hotspot creation (auto-tethering) so sharing works with zero prior network setup, matching the Xender/ShareIt flow. See `docs/NEARBY_SHARING_DESIGN.md` → *Risks / notes* + *Out of scope for MVP*.
- ✅ **Open with / share target** — the app registers as a handler for `ACTION_VIEW` (images, audio, video, text, PDF, EPUB, archives, APKs) and `ACTION_SEND` / `SEND_MULTIPLE`, so it shows up in other file managers' "Open with" lists and in the system share sheet. Opening a file launches the built-in viewer (media/text/PDF/EPUB/archive) instead of a 3rd-party app.

---

## 🧰 Requirements

- **Flutter** — `3.44.9` (stable channel)
- **Dart** — `3.12.2` (bundled with Flutter)
- **Java** — JDK `17` (required by AGP 9 / Gradle 9)
- **Android Studio / SDK** — SDK 36, build-tools 36.0.0, platform-tools
- **Python** — `3.12` on the build host (Chaquopy uses it as its build Python
  when bundling yt-dlp for the Universal Downloader)

Check your setup:

```bash
flutter doctor
flutter devices
```

## 📦 Dependency management

Operate on the project folder (`project/`) first — it is its own Flutter package.

| Tool | Scope | Version |
| --- | --- | --- |
| Flutter | framework | `3.44.9` |
| Dart | language/SDK | `3.12.2` |
| Android Gradle Plugin | `android/settings.gradle` | `9.0.1` |
| Kotlin | `android/settings.gradle` | `2.3.20` |
| Chaquopy | `android/settings.gradle` | `17.0.0` (Python 3.12, bundles `yt-dlp`) |
| Gradle | `android/gradle/wrapper/gradle-wrapper.properties` | `9.2.1` |
| Java toolchain | `android/app/build.gradle` | 17 |

- **Pub packages** (`lib`, `third_party/`) are pinned in `pubspec.yaml`/`pubspec.lock`.
- **Drift + build_runner** versions must move together (`drift` ↔ `drift_dev`); regenerate
  `*.g.dart` after any bump:
  ```bash
  dart run build_runner build --delete-conflicting-outputs
  ```
- **Android toolchain versions** live in `android/settings.gradle` (AGP/Kotlin) and
  `gradle-wrapper.properties` (Gradle); keep them compatible — AGP 9.x requires Java 17.
- A vendored copy of `video_thumbnail` lives in `third_party/video_thumbnail` with its own
  `android/build.gradle` (AGP 8.0.2, Java 17) — make sure it stays buildable when bumping AGP.
- After any Flutter/Dart upgrade, run:
  ```bash
  dart format lib test
  flutter analyze
  flutter test
  ```
  Deprecated-but-valid API calls (`withOpacity`, `CardTheme`, `Matrix4.scale`, …) break or
  emit lints on newer SDKs and should be migrated as part of the same upgrade.

<details>
<summary>Install dependencies from repo root vs. project folder</summary>

Local Android SDK location referenced by docs assumes Linux Mint/Ubuntu
`/usr/lib/android-sdk`.

**From the project folder (`project/`):**

```bash
flutter pub get
```

**From repo root:**

```bash
cd project
flutter pub get
```

</details>

---

## 🚀 Run on Android

Start an emulator or connect a device, then:

```bash
flutter run -d android
```

If multiple Android devices are connected, target one explicitly:

```bash
flutter devices
flutter run -d <device-id>
```

Detach from the terminal while leaving the app running with <kbd>d</kbd>, or quit with
<kbd>q</kbd>. While running: <kbd>r</kbd> hot reload, <kbd>R</kbd> hot restart.

## 📡 Android Wireless Debugging

### First-time pairing (break USB once)

```bash
adb devices
adb tcpip 5555
adb connect $(adb shell ip route | awk '{print $9; exit}'):5555
flutter run
```

After `adb connect` succeeds, unplug USB. Hot reload still works with <kbd>r</kbd>.

If the phone already has wireless debugging paired from Developer options, later runs are
usually only:

```bash
adb connect <phone-ip>:<port>
flutter run -d <phone-ip>:<port>
```

<details>
<summary>Build and install a debug APK on a connected phone</summary>

**Remote debug build + install — use exactly this when asked for remote debugging:**

```bash
flutter build apk --debug && adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

The `-r` reinstalls over the current build. Requires the phone to be reachable over
`adb` (see the USB `adb tcpip 5555` step above for wireless setup).

Launch the installed app from terminal:

```bash
adb -s <device-id> shell monkey -p com.ajayff4.fileexplorer 1
```

</details>

If Android builds fail because SDK licenses are not accepted:

```bash
flutter doctor --android-licenses
```

On Linux Mint/Ubuntu, if the SDK is installed at `/usr/lib/android-sdk`, use the full
`sdkmanager` path with `sudo` (system-owned folder):

```bash
sudo /usr/lib/android-sdk/cmdline-tools/13.0/bin/sdkmanager \
  --sdk_root=/usr/lib/android-sdk \
  --licenses
```

This project compiles Android with **SDK 36** (Flutter's default `compileSdk`). If SDK 36
or the requested build tools are missing, install them:

```bash
sudo /usr/lib/android-sdk/cmdline-tools/13.0/bin/sdkmanager \
  --sdk_root=/usr/lib/android-sdk \
  "platforms;android-36" \
  "build-tools;36.0.0" \
  "platform-tools"
```

---

## 📱 Supported platforms

**The product target is Android phones.** The entire storage/media stack is native
Android — filesystem browsing, MediaStore queries, ZIP preview, and transfers are
built on `dart:io` and Android MethodChannels, so **web is not supported** (there is no
filesystem to explore, and the platform channels have no web implementation), and
desktop has no platform channel or HC support. Only Android builds should be
considered functional.

| Platform | Status | Notes |
| --- | --- | --- |
| Android | ✅ | The real target — everything works here. |
| iOS | ⚠️ | Scaffolded only; no iOS storage channel implementations. |
| Web | ❌ | Not supported — `dart:io`/Android channels have no web path. |
| Desktop (Linux/Windows/macOS) | ⚠️ | `dart:io` partial; storage channel implementations are Android-only. |

---

## 🔨 Build commands

The app ships two Android **flavors**: `standard` keeps the Play-safe direct HTTP
downloader but excludes the media engine (Chaquopy/Python/`ffmpeg`/`yt-dlp`):

| Flavor | Target | Downloader |
| --- | --- | --- |
| `universal` | Sideload / F-Droid / GitHub | ✅ direct HTTP + media engine |
| `standard` | Google Play | ✅ direct HTTP only; no media engine |

```bash
# Full app (direct + media downloads)
flutter build apk --flavor universal --dart-define=ENABLE_DOWNLOADER=true

# Play Store build (direct HTTP; media engine disabled)
flutter build apk --flavor standard --dart-define=ENABLE_DOWNLOADER=false

# App bundle for Play
flutter build appbundle --flavor standard --dart-define=ENABLE_DOWNLOADER=false
```

> The `ENABLE_DOWNLOADER` flag is compile-time (`const bool.fromEnvironment`) and now
> gates only the **media engine** (`enableMediaDownloader`). The direct HTTP downloader,
> queue, history, and downloader screens ship in both flavors. The Chaquopy Gradle plugin
> is skipped for standard-only builds, and only `universal` configures a Python version +
> `pip install yt-dlp`, so `standard` ships with no Python/yt-dlp/libchaquopy/FFmpeg. See
> `docs/PLAY_STORE_FLAVORS.md` for the rationale and trace-verification steps.

- **Android debug APK** — `flutter build apk --debug`
- **Android release APK** — `flutter build apk --release`
- **Android App Bundle** — `flutter build appbundle`
- **Linux desktop build** — `flutter build linux` — CLI history only; Linux support is planned for the future

---

## ✅ Quality checks

```bash
dart format lib test
flutter analyze
flutter test
```
```text
- Run the full local verification pass above after changes.
- Do not add comments unless asked; do not touch CHANGELOG.md / ROADMAP.md unless asked.
```

---

## ⚙️ Code generation

Drift and `build_runner` power the local metadata DB. Run generators after schema/table
changes:

```bash
dart run build_runner build --delete-conflicting-outputs
```

Watch mode during active schema/model work:

```bash
dart run build_runner watch --delete-conflicting-outputs
```

---

## 🏗️ Project Structure

```text
lib/
  app/
    app.dart
    router/
    theme/
  features/
    analyzer/
    archive/
    downloader/
    encryption/
    explorer/
    favorites/
    home/
    media/
    recents/
    recycle_bin/
    search/
    settings/
    storage_permissions/
    transfers/
  shared/
    archive/
    database/
    formatters/
    widgets/
```

The codebase is organized feature-first so platform storage, transfer engine, search,
settings, and future tools can grow without turning `lib/` into one large shared folder.

---

## 📚 See also

- `CHANGELOG.md` — chronological progress log.
- `ROADMAP.md` — planned work and status per feature.
- `docs/ROUTING.md` — navigation model (added on real-device routing work).
- `docs/DOWNLOADER.md` — Downloader architecture (shared direct HTTP + universal media engine).
- `docs/MULTI_WINDOW_DESIGN.md` — in-app multi-window design (per-window `GoRouter` + `ProviderContainer`, `WindowHost`, thumbnail switcher).
- `docs/MEDIA_STORE_IMPLEMENTATION.md` — MediaStore integration strategy across the app.
- `docs/NATIVE_ARCHIVES.md` — native archive handling.