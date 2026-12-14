# Downloads (issue 366): the page's `WebPage` gets a navigation decider (`WebKitNavigationDecider`) that cancels a navigation whose action has `shouldPerformDownload` (a `download` attribute) or whose response WebKit cannot show or marks as an attachment, and starts a `WebKitDownload` instead

The SwiftUI API hands its owner no `WKDownload` (a `.download` policy would download into nowhere the app can see), so the file is fetched again with a `URLSessionDownloadTask`: one more request (now with WebKit's cookies and, for a download link, the page's own request; see above).
Rejected: AppKit or `WKWebView`'s download delegate.
The cancelled navigation ends with `WebKitErrorDomain` 102 (frame load interrupted), which is not reported as a failure.
`WebKitDownloadStarter` reserves the file name with an empty file at once, so two downloads of the same name never pick the same file; an HTTP error status fails the download rather than saving the error page.
