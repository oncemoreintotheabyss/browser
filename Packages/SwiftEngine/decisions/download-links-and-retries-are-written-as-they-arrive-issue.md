# Download links and retries are written as they arrive (issue 505): `DocumentFetcher.stream(_:)` uses the transport's `fetchStreaming` for `http` and `https`, and `SwiftDownload` writes each chunk to the file (`DownloadFile`), counting `bytesReceived` against the `Content-Length`; Cancel stops the fetch and removes the file

A navigation that turns out to be a download has already read its body whole (it had to look at the type first), so that one is still saved at once, without progress.
Chunks are written on the main actor; they are tens of kilobytes, but a very fast large download would be better written off it.
