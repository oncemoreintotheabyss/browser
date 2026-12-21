# Files whose cases are in the script run whole and replace their ports

`urlpattern-constructor.any.js`, `urlpattern-empty-regexp-group.html`, and `urlpattern-hasregexpgroups.any.js` run whole through WPTTestharness in JavaScriptCore, judging the binding as well as this package, and their Swift ports are deleted.
Running a file whole and keeping its port would count each subtest twice in the "wpt urlpattern" row.
`urlpattern.any.js` and its `.https` twin run whole too, and their Swift data driver is deleted (#1931): the page `fetch()`es `urlpatterntestdata.json` from this run's wptserve through Fetch's `WPTPageFetcher` (#1929), so the tests run under `script/wpt-server`.
So do the `tentative` files, since the page's `URLPattern` class has `compareComponent()` and `generate()` (#1977), and the last of the Swift data drivers is deleted (#1991).
A fetcher that reads the suite folder from disk was rejected: it would stand in for wptserve, a second server beside the one Fetch's tests already drive.
