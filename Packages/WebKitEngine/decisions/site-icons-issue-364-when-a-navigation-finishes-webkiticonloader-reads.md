# Site icons (issue 364): when a navigation finishes, `WebKitIconLoader` reads the document's `<link>` elements with `callJavaScript` in the `defaultClient` content world (so page scripts cannot see or change the call), ranks them with `IconLink.ranked`, and fetches them in turn until one decodes as an image (ImageIO)

The fetch is `URLSession`, since `WebPage` has no API to fetch a resource through WebKit's own networking: a fresh ephemeral session with a copy of WebKit's cookies (`WebKitCookieSession`, issue 486), so an icon behind a login loads; it still skips WebKit's cache.
Rejected: `fetch()` from the page's JavaScript (cross-origin icons on a CDN fail CORS) and AppKit or `WKWebView` routes.
The previous icon stays until the next document finishes, so a same-site navigation does not flash an empty icon.
A newer navigation cancels an icon fetch still under way.
