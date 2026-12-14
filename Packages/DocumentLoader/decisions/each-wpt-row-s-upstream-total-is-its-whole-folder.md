# Each wpt row's upstream total is its whole folder, counted by `WPTSubtests`

(issue 577).
`WPTNotRunYetTests` reports every test file of `html/syntax/charset`, `parsing-html-fragments`, and `xmldecl` that no ratchet runs as not run yet, with its subtests counted in JavaScriptCore through the test-only dependency on `WPTSubtests`, and a ported file's upstream total is counted the same way.
The files run are found, not listed: the ported fixtures, the pages at the top of the charset folder, and the XML declaration pages.
`encoding` is the Encoding Standard's folder, which TextEncoding reports whole; the five files of it ported here are reported here with their counted totals, and TextEncoding leaves them out, so the area counts each file once.
Rejected: reporting all of `encoding` here too, which would count it twice.
