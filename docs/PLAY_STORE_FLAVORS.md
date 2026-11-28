# Play Store Flavors — `universal` vs `standard` (adversarial / rejection-proof plan)

> **Persona for this document:** I am the Play Store reviewer whose job is to
> reject your app. I am looking for *any* trace that the `standard` build is (or
> was) a **media-site downloader** — `yt-dlp`, Python/Chaquopy, the media engine
> channel, the bundled FFmpeg fallback, site-extraction copy, a hidden runtime
> switch, or a misleading listing. Direct `http(s)://` file downloads are
> Play-safe and intentionally ship in both flavors; do not confuse them with
> the gated media engine. Every control below exists to survive **me**. If even
> one media-engine control is missing, I will find the trace and reject
> `standard`.

Flavors:

| Flavor | Contents | Target |
| ------ | -------- | ------ |
| `universal` | Everything: direct HTTP downloads + the media engine (yt-dlp/Python/FFmpeg) | Sideload / F-Droid / GitHub |
| `standard` | Direct HTTP downloads + all non-downloader features; **no media engine** | Google Play Store |

---

## 1. The reviewer's rejection checklist (threat model)

For each item, the **Probe** is what I (the invigilator) would run, the
**Hideout** is where a trace could survive, and the **Control** is the exact
fix that makes `standard` clean.

| # | What I'd reject for | Probe I run | Where a trace hides | Control |
| - | ------------------- | ----------- | ------------------- | ------- |
| 1 | Bundled `yt-dlp` / Python / FFmpeg fallback | `unzip -l app-standard-release.apk \| grep -iE "yt_dlp\|python\|libpython\|libchaquopy\|libffmpeg"` | `src/universal/python/`, chaquopy pip, native `.so` | Move Python + FFmpeg to `src/universal`; apply chaquopy **only** for `universal` (§2.1) |
| 2 | Media-engine channel strings | `strings classes.dex \| grep "com.ajayff4.fileexplorer/downloader"` | `MainActivity.kt` channel registration; `platform_media_download_engine.dart` | Per-flavor no-op bridge: `src/standard` ships an empty `maybeSetupDownloaderBridge`; the Dart media engine is gated out (§2.4, §3) |
| 3 | "Universal Downloader" / "yt-dlp" / "YouTube" / media-extraction copy | `strings` over the whole APK (DEX + resources) | `core_features_screen.dart`, `home_screen.dart`, `downloader_screen.dart` | Media copy is gated behind `enableMediaDownloader`; the direct-file UI stays generic (§3) |
| 4 | Undeclared direct-download history | compare the Play Data Safety form with `download_task_rows` | `DownloaderDatabase` (present in both flavors by design) | **Declare** download history/source URLs in Data safety; the direct downloader is intentionally advertised (§3.3, §4) |
| 5 | Hidden runtime media-engine re-enable switch | static analysis for remote config / `SharedPreferences` / `dart:io` env reads that flip the media engine on | a runtime `bool` flag instead of compile-time | **Compile-time only:** `bool.fromEnvironment('ENABLE_DOWNLOADER')` → `enableMediaDownloader`. No runtime path can re-enable it (§3.1). Forbidden. |
| 6 | Undeclared third-party native code | `unzip -l \| grep "\.so"` for python/chaquopy/ffmpeg libs | chaquopy plugin applied unconditionally | chaquopy `apply plugin` is conditional on the `universal` task (§2.1) |
| 7 | Misleading store listing | read the Play Console description + screenshots | listing advertises media-site extraction that `standard` lacks | Advertise direct HTTP downloads; do **not** show Media mode/site logos in `standard` screenshots (§4) |
| 8 | Data-safety mismatch | compare declared data vs actual tables | `download_task_rows` logs source URLs in both flavors | Declare download history/URLs; do not claim the downloader is absent (§4) |

**Verified-clean facts (so we don't waste controls on non-issues):**
- `pubspec.yaml` has **no** downloader-only Flutter plugin — the Chaquopy bridge is hand-rolled over a `MethodChannel`, so there is no plugin whose native code leaks into every flavor. *Never add a downloader plugin; it would break this guarantee.*
- There is **no** `l10n` / `.arb` catalog — every user-facing string is a Dart literal, so tree-shaking removes them completely. *If i18n is ever added, the ARB files (resources, not tree-shaken) must also be flavor-gated, or strings survive.*
- `AndroidManifest.xml` declares only generic permissions (`INTERNET`, storage, camera, Wi-Fi/nearby). `INTERNET` is also used by the direct HTTP downloader and nearby sharing — have this one-line justification ready.
- The `standard` APK intentionally contains the direct downloader UI, `HttpDirectDownloadEngine`, download queue/history, and `download_task_rows`. Those are Play-safe file downloads, not media extraction, and must be declared in Data safety.
- `omx.ffmpeg.` (an Android codec-name literal from `video_player`/ExoPlayer) and `PROVIDER_GOOGLE_YOUTUBE` (from ML Kit barcode scanning) appear in stock dependency code. They are **not** the bundled media engine; use the targeted probes in §6.

---

## 2. Layer 1 — Android (the layer tree-shaking can't touch)

### 2.1 Apply Chaquopy **only** for `universal`

A reviewer scanning `standard` for `libpython3.12.so` / `libchaquopy.so` will
reject if the plugin is applied at all. Chaquopy is applied with a conditional
legacy `apply`; `standard`-only builds skip the plugin entirely, while mixed
builds (plain `flutter build`) still need it for the `universal` variant:

```gradle
def taskNamesLower = gradle.startParameter.taskNames*.toLowerCase()
def standardOnlyBuild = !taskNamesLower.isEmpty() &&
    taskNamesLower.every { it.contains('standard') } &&
    taskNamesLower.every { !it.contains('niversal') }
if (!standardOnlyBuild) {
  apply plugin: 'com.chaquo.python'
}

if (!standardOnlyBuild) {
  chaquopy {
    productFlavors {
      universal {
        version "3.12"
        extractPackages("yt_dlp_plugins")
        pip { install "yt-dlp" }
      }
    }
  }
}
```

Always build flavors explicitly for release (`--flavor standard` or
`--flavor universal`); an aggregate build names both flavors and therefore
applies the plugin.

Keep `id "com.chaquo.python" version "17.0.0" apply false` in
`android/settings.gradle` (unchanged). `gradle.properties` keeps
`disable-abi-filtering=true` (only matters when chaquopy is applied).

### 2.2 Keep Python + ffmpeg in `src/universal`

| Location | Flavor |
| -------- | ------ |
| `android/app/src/universal/python/` | `universal` only |
| `android/app/src/universal/jniLibs/<abi>/libffmpeg.so` | `universal` only |
| `android/app/src/universalDebug/jniLibs/x86_64/libffmpeg.so` | `universal` debug only |
| `android/app/src/universal/assets/ffmpeg/` (`LGPL-2.1.txt` + `PROVENANCE.md`) | `universal` only |

Chaquopy scans the flavor's `python/` dir, so `universal` bundles it and
`standard` has nothing. No `python/`, no `libffmpeg.so`, and no FFmpeg
provenance ships in `standard`. The `standard` Kotlin source set still provides
a no-op `ReencodeVideoMerger` with the same signature as the universal
implementation; the class name is generic so the DEX carries no FFmpeg media
engine tell.

### 2.3 Flavor dimensions

```gradle
android {
  flavorDimensions "store"
  productFlavors {
    universal { dimension "store" }
    standard  { dimension "store" }
  }
}
```

Keep `minSdk = 24` for both (simpler; `standard` doesn't need Chaquopy's floor
but paying it costs nothing). Keep the same `applicationId` so `standard` is a
normal Play update of the listing.

### 2.4 Kotlin channel seam (no-op in `standard`)

`MainActivity.kt` (stays in `src/main/java`) must not contain the channel
strings. Move the registration into a per-flavor top-level function with the
**same signature** in each flavor source set:

- `src/universal/java/.../DownloaderBridge.kt`
  → `fun maybeSetupDownloaderBridge(activity: MainActivity, engine: FlutterEngine)`
  registers `MethodChannel com.ajayff4.fileexplorer/downloader`,
  `EventChannel com.ajayff4.fileexplorer/downloader/events`, and extracts
  FFmpeg.
- `src/standard/java/.../DownloaderBridge.kt`
  → the **same** signature with an **empty body**.

`MainActivity.configureFlutterEngine` calls
`maybeSetupDownloaderBridge(this, flutterEngine)`. Each flavor compiles its own
implementation; `standard` emits **zero** media channel strings and **zero**
Python glue. (A runtime `if (flavor == "standard") return;` guard is
*insufficient* — the strings would still be in the DEX. The no-op source set is
the only safe form.)

---

## 3. Layer 2 — Dart (compile-time flag + tree-shaking)

### 3.1 The flag — compile-time, never runtime

`lib/shared/config/flavor_config.dart`:

```dart
const bool enableMediaDownloader =
    bool.fromEnvironment('ENABLE_DOWNLOADER', defaultValue: true);
```

`const bool.fromEnvironment` makes every `if (enableMediaDownloader)` branch
compile-time dead under `--dart-define=ENABLE_DOWNLOADER=false`, so the compiler
discards the branch **and** any import only that branch used. **Hard rule: no
runtime switch** (no `dart:io` env read, no `SharedPreferences`, no remote
config). A runtime flag would keep the media engine in the binary and fail
probe #5. The direct HTTP downloader is not gated.

### 3.2 Gate every media-engine reference

A single surviving reference keeps the **entire** media graph (and its strings)
linked. Gate all of:

| File | Gate |
| ---- | ---- |
| `lib/features/downloader/data/repositories/download_engine_io.dart` | Build `RoutingDownloadEngine(media: enableMediaDownloader ? PlatformMediaDownloadEngine() : null)`; the direct engine is always present. |
| `lib/features/downloader/presentation/downloader_screen.dart` | Media/Direct mode chips, video/audio/quality/playlist controls, cookies row, and the update action. Keep the generic Direct-file UI. |
| `lib/features/downloader/presentation/controllers/downloader_controller.dart` | Cookies/update methods that call `MediaDownloadEngine`; direct lifecycle stays shared. |
| `lib/features/home/presentation/core_features_screen.dart` | Only the media-specific description; the Downloader entry itself ships in both flavors with generic copy ("download files and media links"). |

The Downloader routes, Home tile, window icon, and `download_task_rows` are
**not** gated: direct HTTP downloads are intentionally available in `standard`.

```dart
media: enableMediaDownloader ? PlatformMediaDownloadEngine() : null,
```

```dart
if (enableMediaDownloader) ...[
  ChoiceChip(label: const Text('Media'), ...),
],
```

### 3.3 The downloader database ships in `standard`

`DownloadTaskRows` lives in the feature-local `DownloaderDatabase` and is
immutable in both flavors. Unlike the old plan, this table is **not** hidden:
the direct downloader persists source URLs and history in `standard`, so the
Play Data safety form must declare downloads/URLs. Probe #4 is satisfied by
disclosure, not by removal.

### 3.4 Media-only code tree-shaken from `standard`

With the flag off, these are referenced only from gated branches and vanish:
`platform_media_download_engine.dart`, `media_download_engine.dart`, the media
update sheet, cookie/update controller paths, and the yt-dlp UI strings.
**Retained intentionally:** `http_direct_download_engine.dart`,
`routing_download_engine.dart`, `direct_download_engine.dart`, the controller,
screen, browse view, settings, and downloader database.

---

## 4. Store-listing & console hygiene (defeats probes #7, #8)

The APK is only half the review. The Play Console listing is read too:

- **Description & screenshots** for the `standard` track may advertise direct
  `http(s)://` downloads, but must not mention or depict Media mode, site
  extraction, cookies, the media-engine updater, or site logos. Keep the
  `universal` narrative separate.
- **Data safety form** must declare download history/source URLs for
  `standard`; the `download_task_rows` table intentionally exists and stores
  pasted URLs. Do not claim the downloader is absent.
- **App title / icon**: identical is fine; the generic "Downloader" wording is
  accurate for both flavors.

---

## 5. Build commands

```bash
# universal (sideload / F-Droid / GitHub) — direct + media downloads
flutter build appbundle --flavor universal --dart-define=ENABLE_DOWNLOADER=true
flutter build apk         --flavor universal --dart-define=ENABLE_DOWNLOADER=true

# standard (Google Play) — direct HTTP downloads only; no media engine
flutter build appbundle --flavor standard --dart-define=ENABLE_DOWNLOADER=false
flutter build apk         --flavor standard --dart-define=ENABLE_DOWNLOADER=false
```

Optional hardening for `standard`: add `--obfuscate --split-debug-info=build/symbols`
so any symbol that survives accidental retention is mangled (defense in depth;
tree-shaking is the real control).

---

## 6. Invigilator acceptance — final verification on the `standard` artifact

Run **all** of these against the `standard` build. The media-engine probes must
return **nothing**; the direct downloader and `download_task_rows` are expected
in `standard`.

```bash
APK=build/app/outputs/flutter-apk/app-standard-release.apk
OUT=/tmp/apk-standard
rm -rf "$OUT" && mkdir -p "$OUT" && unzip -q "$APK" -d "$OUT"

# Probe 1 & 6: no Python / yt-dlp / Chaquopy / bundled FFmpeg native assets
unzip -l "$APK" | grep -iE "yt_dlp|python|libpython|libchaquopy|libffmpeg|chaquopy"
# expected: empty

# Probe 2: no media-engine channel or bridge symbols in the DEX
cat "$OUT"/classes*.dex | strings | grep -E "com\.ajayff4\.fileexplorer/downloader|ChaquopyDownloadEngine|PlatformMediaDownloadEngine|YtDlp|yt_dlp"
# expected: empty

# Probe 3: no media-engine copy in the Dart AOT snapshot
strings "$OUT"/lib/arm64-v8a/libapp.so | grep -Ei "yt.?dlp|chaquopy|youtube|instagram|pypi"
# expected: empty
# note: `twitter`/`TextInputType.twitter` from the Flutter framework and
# `omx.ffmpeg.` from video_player/ExoPlayer are stock dependency strings, not the
# media engine. Do not use broad `grep -i ffmpeg` or `grep -i twitter` probes.

# Probe 4: direct-downloader DB is present by design (not a rejection)
grep -rn "download_task_rows" lib/features/downloader/data
# expected: matches — declare download history/URLs in Data safety

# Probe 5: no runtime switch that could re-enable the media engine
grep -rn "Platform.environment" lib/features/downloader
# expected: empty
grep -rn "ENABLE_DOWNLOADER" lib | grep -v "flavor_config.dart"
# expected: empty
```

Expected: probes 1, 2, 3, and 5 empty; probe 4 present by design. Then:

```bash
flutter analyze          # clean except the pre-existing storage_config info lint
flutter test             # 293 pass + 2 skipped + 1 pre-existing unrelated failure
```

Device smoke test: `standard` shows **Downloader** everywhere but only the
Direct file mode (no Media chip, cookies, or updater); `universal` shows the
Direct/Media toggle and still downloads media via the Chaquopy bridge. Direct
`http(s)` downloads should work in both.

---

## 7. Implementation checklist

- [x] `android/app/build.gradle`: `flavorDimensions "store"` + `universal`/`standard`; Chaquopy configured only for `universal`.
- [x] `android/app/src/universal/python/` (formerly `src/main/python/`).
- [x] FFmpeg in `src/universal/jniLibs/<abi>/libffmpeg.so` (+ `src/universalDebug`); license/provenance under `src/universal/assets/ffmpeg/`.
- [x] `src/universal/java/.../DownloaderBridge.kt` (real) + `src/standard/java/.../DownloaderBridge.kt` (empty); `MainActivity` calls `maybeSetupDownloaderBridge`.
- [x] `lib/shared/config/flavor_config.dart` (`enableMediaDownloader`, `const bool.fromEnvironment`, compile-time only).
- [x] Gate the media engine, Media UI, cookies, and update sheet; keep the direct downloader shared.
- [x] Keep `DownloadTaskRows` feature-local; it intentionally ships in both flavors.
- [x] Build `universal` and `standard`; run §6 media-engine verification — all empty (2026-11-15).
- [ ] Update the `standard` Play Console listing (direct downloads only) and Data safety form (declare download history/URLs).
- [ ] Device smoke test of direct downloads + pause/resume in both flavors.
