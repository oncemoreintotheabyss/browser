# The `wpt url` row's upstream total is the whole `url` directory (issue 585)

Each data file the ratchets run counts as its cases, and stands for the test file that reads it (`url-constructor.any.js` for `urltestdata.json`, and so on); every other test file is reported as not run yet with its subtests, counted by running it in JavaScriptCore through the test-only dependency on `WPTSubtests` (which brings `HTMLParser`; the library itself still depends on nothing).
Each file is counted in one global scope, though web-platform-tests runs an `.any.js` file in a window and a worker: the scopes exercise the same parser, so counting both would only double the denominator.
A file the counter finds no subtest in counts one, and a count that is only a lower bound (`idlharness.any.js`, whose subtests come from IDL) is reported as it is: either way the row cannot be complete while the file is not run.
Rejected: leaving those files out, which hid most of the suite.
