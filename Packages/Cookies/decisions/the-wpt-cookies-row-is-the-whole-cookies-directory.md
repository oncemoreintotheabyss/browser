# The "wpt cookies" row is the whole `cookies/` directory

(issue 576).
Ported files report against their counted upstream totals; every other test file is reported as not run yet with its subtests counted through the test-only dependency on `WPTSubtests`, so the row cannot read as done while most of the directory (which needs a DOM, frames, or a server) is not run.
A count that is only a lower bound is used as it is, as the other packages do: it can only make the row look less done than it is.
Rejected: keeping ported results off the report as extracts, which hid 218 passing cases.
