# web-platform-tests' `fetch/http-cache` and `request-cache` tests are exported to JSON by the `jsc` shell and committed, like cache-tests

The files build their tests with a little JavaScript (loops over statuses, `http_content()`, `location`, `now`), which `script/export-wpt-http-cache` evaluates, loading the runner and the file into one global as a page would, with `http_content()` made deterministic and `new Date()` the test clock's start.
Rejected: evaluating them in JavaScriptCore at test time (Fetch's subtest counter does, but the tests would then depend on a JavaScript engine to read data), and transcribing them by hand.
The port keeps `http-cache.js`'s quirks: a sent header is compared only when its third member is `true`, a request marked `skip` shifts the data of the requests after it, and a request that never reached the server fails only when its entry is checked.
