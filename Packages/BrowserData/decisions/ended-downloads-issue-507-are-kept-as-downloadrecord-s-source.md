# Ended downloads (issue 507) are kept as `DownloadRecord`s (source, file, size, failure, when it ended) in one JSON document, like the session: at most a hundred, newest first, read and written whole, never queried

A download in progress is not kept; one that a relaunch interrupted is lost.
