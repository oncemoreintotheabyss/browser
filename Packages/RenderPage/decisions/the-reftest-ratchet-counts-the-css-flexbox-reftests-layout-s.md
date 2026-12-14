# The reftest ratchet counts the css-flexbox reftests; Layout's "wpt css-flexbox" row counts the folder's check-layout pages and its other tests, and stops counting the reftests as not run in #1302, so no test is counted twice

Both pick pages with `WPTTestDirectory` and `kind()`, a test-only dependency, so the sets cannot drift.
A page with any `script` is not run: telling a script that only answers a click from one that changes the page at load needs a JavaScript parser.
Rejected: one ratchet test per subfolder, which would spread a folder's list over many files; shards inside the test give the same speed.
