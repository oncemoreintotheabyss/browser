# wpt pages are parsed by `DocumentParser`, and their scripts run by a test-only interpreter

(issue 1001; its interpreter is replaced by the decision above).
This reverses the rejection of `HTMLParser` below for wpt's own pages: running a page as it is beats porting it, the test target already depended on `HTMLParser` through `WPTSubtests`, and tree construction now passes html5lib's tests.
Hand-written fixtures stay XML.
The interpreter knows only the JavaScript these pages use, and grows when a page needs more.
Rejected: running the scripts in JavaScriptCore with a stand-in DOM, which would put a second JavaScript engine's behavior into this package's measure and need a bridge as large as the interpreter; and one Swift reader per file's helpers, which breaks whenever a file's helper changes.
