# Downloads (issue 366): the app adds `BrowserUI`'s `DownloadsWindow` scene on macOS, and the sandbox may read and write the user's Downloads folder (`ENABLE_FILE_ACCESS_DOWNLOADS_FOLDER = readwrite`, which signs in `com.apple.security.files.downloads.read-write`), where pages save downloads

Rejected: asking where to save each download (a save panel is AppKit, and browsers default to Downloads).
