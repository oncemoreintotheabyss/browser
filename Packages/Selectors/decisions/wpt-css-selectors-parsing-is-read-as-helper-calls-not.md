# wpt `css/selectors/parsing/` is read as helper calls, not run in JavaScriptCore

(issue 1000).
The helpers' bodies need `querySelector`, `insertRule`, and `selectorText`, which would have to be stood in for in Swift anyway, so reading the calls and doing the helper's work in Swift is the same work without an engine.
The reader is checked against `WPTSubtestCounter`, which does run the file, so a call it misses fails the test.
The hand ports of these files were dropped; their deviations are now expected failures.
Rejected: keeping the ports beside the run files, two copies of one case.
