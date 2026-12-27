# Coverage checks write no conformance record

A coverage check reports its problems as test failures and writes nothing to `Tests/ConformanceResults/`.
Writing a row per area was rejected for now: a row's `passing` and `total` count test cases run against a suite, and features implemented out of features upstream defines is another measure, which would change what the site's numbers mean.
Showing coverage on the site needs a record and a section of its own, which is #3447.
