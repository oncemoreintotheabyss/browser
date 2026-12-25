# `contentView` changes none of `WebView`'s behavior

Swipe-to-navigate, magnification, and link previews stay at WebKit's defaults; the app can ask for them through the contract later.
`WebKitContentView` adds only what keeps the page's scroll position from one view to the next.
