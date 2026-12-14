# The host's own frames come only when wanted

With a `frameInterval`, the main actor host provides a rendering opportunity every interval only while some document has animation frame callbacks or `requestRendering()` was called, so an idle page does not wake the app sixty times a second.
An app with a display link sets `frameInterval` to nil and calls `renderingOpportunity()` itself; no AppKit or UIKit display link is used here.
