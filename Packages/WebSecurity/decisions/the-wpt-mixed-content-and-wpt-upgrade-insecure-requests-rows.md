# The "wpt mixed-content" and "wpt upgrade-insecure-requests" rows' upstream totals are their whole directories

(issue 584).
`WPTNotRunYetTests` reports every test file not run as not run yet, with its subtests counted in JavaScriptCore through the test-only dependency on `WPTSubtests`; the bootstrap fetches `common` and `resources` for it.
A file the counter finds no subtest in counts one; a lower bound is reported as it is.
Rejected: the `spec.src.json` data alone as the row, which shows ✅ with no generated test run.
