# Changelog

## Unreleased

- `BrowserWindow`, the root view: a single tab with an address bar, back, forward, reload or stop, a loading progress bar, the page title as the window title, and the engine's content view.
- `BrowserTabViewModel`: one tab's page, address bar text, title, loading state, and navigation actions, tested against a fake engine.
- `TypedAddress` turns address bar text into a URL: text with a scheme is used as written, a bare host is loaded over HTTPS.
- Generated the BrowserUI package.
