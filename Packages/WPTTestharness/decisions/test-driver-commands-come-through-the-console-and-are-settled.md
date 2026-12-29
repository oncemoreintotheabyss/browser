# test_driver commands come through the console and are settled by a script

This package's `testdriver-vendor.js` writes each command as one marked line of JSON to the console, as `testharnessreport.js` writes the results, and the adapter settles its promise by running a short script as a task of the page's run.
Rejected: a `test_driver` binding in `ScriptEngineInterface`, which would make every engine carry a test runner's API; upstream's wptrunner reaches its browsers through a message channel in the page for the same reason.
Rejected: implementing the cookie commands in JavaScript over `cookieStore` and `document.cookie`, which cannot see HttpOnly cookies and would test the Cookie Store API with itself.
The vendor script is served only when the caller gives a driver, so a run without one gets upstream's empty file and testdriver.js's own rejections.
