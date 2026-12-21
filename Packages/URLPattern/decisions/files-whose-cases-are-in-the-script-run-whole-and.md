# Files whose cases are in the script run whole and replace their ports

`urlpattern-constructor.any.js`, `urlpattern-empty-regexp-group.html`, and `urlpattern-hasregexpgroups.any.js` run whole through WPTTestharness in JavaScriptCore, judging the binding as well as this package, and their Swift ports are deleted.
Running a file whole and keeping its port would count each subtest twice in the "wpt urlpattern" row.
The files that read a data file (`urlpattern.any.js`, its `.https` twin, and the `tentative` files) stay driven through their data in Swift: the page `fetch()`es the data file, and a page run here has no fetcher that reaches wptserve until Fetch shares its own (issue 1929).
A fetcher that reads the suite folder from disk was rejected: it would stand in for wptserve, a second server beside the one Fetch's tests already drive.
