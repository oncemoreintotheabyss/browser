# HSTS is on for the Swift engine the same way: the app owns one `SQLiteHSTSStore` (`HSTSStoreLocation`, `Browser/<name>.hsts.sqlite`, falling back to an `InMemoryHSTSStore` with a logged error) and hands it to `SwiftEngine(cookieStore:hstsStore:)`, so a site that sent `Strict-Transport-Security` over `https` is loaded over `https` afterwards

No preload list yet (#336).
The project lists `WebSecurity` as a direct package dependency for the same reason as `Cookies`.
