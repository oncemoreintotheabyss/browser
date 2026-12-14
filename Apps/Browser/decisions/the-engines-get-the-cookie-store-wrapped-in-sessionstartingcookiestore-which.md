# The engines get the cookie store wrapped in `SessionStartingCookieStore`, which makes every call wait for the launch's decision to end the last session or keep it (`CookieSessionStart.run()` returns it), so no fetch can send a session cookie that is about to be ended (issue 356)

The wait is one settings read at launch and nothing after.
Rejected: reading the settings synchronously before making the engines (the store is async, and blocking the main thread at launch on a database read is worse), and a launch policy inside the `Cookies` package (when a session ends is the app's decision, as that package's contract says).
