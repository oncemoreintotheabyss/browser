# Cookies are on for the Swift engine

The app owns one `SQLiteCookieStore` (`CookieStoreLocation`, falling back to an `InMemoryCookieStore` with a logged error when the file cannot be opened) and hands it to `SwiftEngine(cookieStore:)`.
At launch `CookieSessionStart` calls `endSession()` unless the last session is restored (the `restoresLastSession` setting is on and no `-HomeURL` was given), so restored tabs keep their session cookies.
A separate file rather than tables in `BrowserData.sqlite`: the `Cookies` package owns its schema, and a private window or a profile can swap the whole store.
(The gap where a page loading in the first instant could send a session cookie from before is closed, see above.)
WebKit keeps its own cookies; the two engines do not share a jar.
The project lists `Cookies` as a direct package dependency, because the app names its types.
