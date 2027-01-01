# A page may block the app on a synchronous XMLHttpRequest

(#4099.)
`XMLHttpRequest` in its synchronous form waits for its answer on the main thread, where every page's scripts run, so a slow server freezes the whole app until it answers or `PageFetcher.synchronousTimeLimit`, 60 seconds, passes.
It is allowed because pages still use it for small requests to their own site, and a page that gets an error from one can stop working.
A page can already freeze the app with a script that never ends (#4019), so this adds no new kind of harm; running scripts off the main thread fixes both.
Rejected: refusing it, which breaks those pages, and a shorter limit for the app alone, which would make the same page work in a test and fail for a reader on a slow network.
