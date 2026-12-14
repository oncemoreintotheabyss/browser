# The Downloads list is kept between launches (issue 507): `DownloadList` follows each download's state and saves a `DownloadRecord` to the store when it finishes or fails (a cancelled one is not kept), and at launch adds the saved ones after this launch's as `SavedDownload`s, which show Show in Finder but neither Cancel nor Retry (the page that could fetch them again is gone)

Clear also forgets the saved ones.
The menu at the end of the tab bar has Downloads on every platform: the window on macOS, a sheet (`DownloadsSheet`) on iOS and iPadOS.
