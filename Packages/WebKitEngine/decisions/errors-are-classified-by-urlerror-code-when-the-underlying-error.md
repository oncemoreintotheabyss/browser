# Errors are classified by `URLError.Code` when the underlying error is a `URLError`, and are `other` with WebKit's `localizedDescription` otherwise (for example `WebKitErrorDomain` 103, a restricted port)

The failing URL is read from the error's `NSURLErrorFailingURLErrorKey` user info, which both domains fill in.
Observed in the macOS 27.2 SDK by loading unreachable URLs: a failed load throws `WebPage.NavigationError.failedProvisionalNavigation` wrapping an `NSError`; a missing file is `NSURLErrorDomain` -1100, a stop is -999, a bad certificate is -1202.
`WebPage.NavigationError`'s other cases (`invalidURL`, `pageClosed`, `webContentProcessTerminated`) become `other` with a description written here, since they carry none.
