# Find in page (issue 508) is JavaScript run with `callJavaScript` in the `defaultClient` content world (`WebKitFindScript`), because `WebPage` has no find API (only `WKWebView` does, and it is not used here)

Matches are ranges in text nodes outside `script`, `style`, and `noscript`, found case-insensitively and painted with the CSS Custom Highlight API (yellow for all, orange for the current one), so the document's nodes are not split or wrapped; only a `<style>` element for the highlight colors is added to the page.
The current match is scrolled to the center.
Each call finds the ranges afresh, so a page that changed or a new document is searched as it is now.
Known limits: a match that spans two text nodes (`app<b>le</b>`) is not found, and text in frames is not searched.
