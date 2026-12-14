# Page zoom (issue 509) is CSS `zoom` on the root element, set with `callJavaScript` from the `defaultClient` world when `zoom` changes and again whenever a navigation finishes

`WebPage` has no page zoom property in the macOS 27.2 SDK (`WKWebView.pageZoom` is not on `WebPage`), and CSS `zoom` lays the page out again at the zoomed width, which is what the contract asks.
It writes the root element's `style` attribute, which page scripts can see and change.
A document shows at its own size for a moment before the zoom lands after a navigation.
