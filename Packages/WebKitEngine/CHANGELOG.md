# Changelog

## Unreleased

- WebKit pages show SVG site icons, drawn to a bitmap by the page.
- WebKit pages fetch their site icon with the page's cookies.
- WebKit downloads carry the page's cookies, and download links keep their request.
- Page zoom works in WebKit pages.
- Find in page works in WebKit pages.
- WebKit pages download files they cannot show, attachments, and download links.
- WebKit pages report their site icon.
- `WebKitEngine.identifier` is `io.github.oncemoreintotheabyss.WebKitEngine`.
- Pages report failed navigations as `lastNavigationFailure`, translated from the errors `WebPage.navigations` throws, including failures of navigations the page started itself.
- `WebKitEngine`: an `Engine` whose pages render with WebKit's SwiftUI `WebPage` and `WebView`.
- Generated the WebKitEngine package.
