# window.open() opens an auxiliary window unless its target names one

`open()` parses its URL against the document's, throwing `SyntaxError` on failure, and then navigates the window its target chooses, as a hyperlink's and a form's target does: one implementation of HTML's rules (`Navigable.choose(_:)`) serves all three (#4101).
When there is none, it opens a new auxiliary window: an about:blank document in the opener's origin, navigated to the URL through the host's `FrameLoading` as a top-level navigation (destination "document") unless the URL is empty.
The window has the opener as its `opener`, even with `noopener`, as the features are not read, and `close()` unloads and detaches it.
A name is looked for in the document's own windows, then the page's, then the windows they opened, the latest first; HTML leaves that order open.
A window opened with `noopener` is in a group of its own, so no other window finds it, as in HTML.
A target that chooses the page's own window navigates nothing, since a page cannot be navigated away from here.
An existing window that `open()` reuses keeps its `opener`, where HTML makes the caller its opener.
Rejected: returning null, the answer for a blocked popup, which it did before (#2111): every page that opens a window and waits for it to post back then times out.
Rejected: renaming a window when its iframe's `name` attribute changes: HTML reads the attribute only as the window is made.
Rejected: closing a window's auxiliary windows when it unloads: a browser keeps them open, and the realms live only as long as the run.
