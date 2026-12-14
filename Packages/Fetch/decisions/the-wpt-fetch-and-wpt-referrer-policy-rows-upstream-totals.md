# The "wpt fetch" and "wpt referrer-policy" rows' upstream totals are the whole `fetch` and `referrer-policy` directories

(issue 578).
`WPTNotRunYetTests` reports every test file no ratchet runs as not run yet, with its subtests counted by running it in JavaScriptCore through the test-only dependency on `WPTSubtests`; the bootstrap fetches both folders whole, with `common` and `resources`.
A ported test file's upstream total is counted the same way, and the ratchet checks it is listed in `filesRun`.
A file another package runs and reports in the same row (`HTTPCache` runs `fetch/http-cache/*.any.js`, `request-cache-*.any.js`, and `conditional-get.any.js`) is listed in `filesRunElsewhere`, so it is not counted twice.
`processing.any.js` and `base64.any.js` run through their data files, whose cases are reported instead.
A file the counter finds no subtest in counts one; a lower bound is reported as it is, so a referrer-policy file not run yet counts one, since the generated tests build their subtests from `common/security-features` at run time, and a generated file that runs counts its scenarios.
The rows went from 237 of 247 to 237 of about 6,200, and from 212 of 212 to 212 of about 9,000.
Rejected: leaving `spec.src.json` as the whole referrer-policy row, which shows ✅ with no generated test ever run.
The directories of the standards built on Fetch (`beacon`, `clear-site-data`, `client-hints`, `cors`, `eventsource`, `subresource-integrity`, `xhr`) are counted here the same way, a row each, until whichever package runs them takes their files over (#925).
