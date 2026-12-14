# Downloads carry WebKit's cookies (issue 506): each fetch uses a fresh ephemeral session holding a copy of `WKWebsiteDataStore.default()`'s cookies (`WebKitCookieSession`), the store a default `WebPage` uses, so a file behind a login downloads

A download link's navigation action gives its `URLRequest`, which is fetched as is (method, body, headers); a response WebKit cannot show gives only its URL, so that one is fetched again as a GET, and a download that answers a form POST is still fetched wrongly.
Cookies the download's response sets stay in the copy.
Rejected: sharing one session (the copy would go stale) and a `.download` policy (the SwiftUI API hands its owner no `WKDownload`).
