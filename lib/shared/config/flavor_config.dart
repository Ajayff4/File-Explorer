/// Compile-time flag controlling whether the yt-dlp media downloader is built
/// in.
///
/// The general HTTP/HTTPS file downloader is always available. This flag only
/// gates yt-dlp-specific media resolution, quality/audio options, cookies, the
/// updater, and the Chaquopy/Python engine, which are compiled into the
/// `universal` flavor.
///
/// Evaluated at compile time (not runtime) so every
/// `if (enableMediaDownloader)` branch is dead under
/// `--dart-define=ENABLE_DOWNLOADER=false` and the compiler can discard the
/// yt-dlp/Python graph, leaving no code or string traces in the shipped
/// `standard` artifact.
const bool enableMediaDownloader =
    bool.fromEnvironment('ENABLE_DOWNLOADER', defaultValue: true);
