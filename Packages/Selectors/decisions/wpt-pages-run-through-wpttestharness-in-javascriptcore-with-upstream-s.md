# wpt pages run through `WPTTestharness`, in JavaScriptCore, with upstream's `testharness.js`

(issue 1346).
The owner chose JavaScriptCore for JavaScript in tests, so the test-only interpreter below was deleted.
The page's selectors are parsed and matched by this package (`PageSelectors`); everything else a page touches is the JavaScriptCoreEngine bindings, so a missing DOM member fails a subtest here until it is added there.
There is no computed style: Selectors does not depend on Style.
Rejected: keeping the interpreter for the pages it ran, two ways to run one page.
