# window.open() always opens a new auxiliary window

`open()` parses its URL against the document's, throwing `SyntaxError` on failure, and then opens a new auxiliary window whatever its target and features say: an about:blank document in the opener's origin, navigated to the URL through the host's `FrameLoading` as a top-level navigation (destination "document") unless the URL is empty.
The window has the opener as its `opener`, even with `noopener`, and `close()` unloads and detaches it.
Rejected: returning null, the answer for a blocked popup, which it did before (#2111): every page that opens a window and waits for it to post back then times out.
Rejected: honoring named targets and `_self`, `_parent`, `_top`: there is no browsing context group whose navigables a name could find yet, and a page here cannot be navigated away from.
Rejected: closing a window's auxiliary windows when it unloads: a browser keeps them open, and the realms live only as long as the run.
