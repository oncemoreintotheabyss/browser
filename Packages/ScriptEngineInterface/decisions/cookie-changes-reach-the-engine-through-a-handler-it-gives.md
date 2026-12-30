# Cookie changes reach the engine through a handler it gives the page's cookies

`CookieStoreAccess.observeChanges(_:)` takes a handler, which the page calls with the changed and deleted cookies the window sees (issue 3810).
The page filters the changes for the window's URL and builds the lists, because Cookies' `ScriptCookieStore` already does both; the engine only makes and fires the event.
It is a method and not a settable property because a page's iframes and popups share its `CookieStoreAccess`, and each window asks for itself.
Rejected: a weak reporter on `DocumentHost`, as `violationReporting` is: whoever gives a page its cookies has no host to report to, and `WPTTestharness` would need a second path beside the one it already wraps.
A handler has no way to be taken back, so the page keeps it as long as the cookies and an engine's handler must hold its realm weakly.
The default reports nothing, so cookies that cannot tell need no code.
