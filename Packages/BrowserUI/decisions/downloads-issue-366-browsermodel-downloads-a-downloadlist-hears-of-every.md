# Downloads (issue 366): `BrowserModel.downloads`, a `DownloadList`, hears of every download any tab's page starts (`connect(_:)` sets the page's `downloadsFolder` and `downloadStarted`, again after an engine switch) and keeps them newest first for the session, so a download goes on being listed after its tab closes

On macOS, `DownloadsWindow` (Window > Downloads, Option-Command-L, as in Safari) lists them with progress, Cancel, Retry, and Show in Finder; Clear removes all but those in progress and leaves the files.
Show in Finder opens the file's folder with `openURL`: selecting the file needs AppKit's `NSWorkspace`.
Rows are told apart by the download object (`identity`).
The status line is `DownloadStatus`, with the system's byte count format.
(The list is now kept between launches and shown on iOS, see above.)
