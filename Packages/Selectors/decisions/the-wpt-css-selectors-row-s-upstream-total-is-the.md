# The `wpt css/selectors` row's upstream total is the whole `css/selectors` directory

(issue 581).
`WPTNotRunYetTests` reports every test file except the three attribute-case files as not run yet, with its subtests counted by running it in JavaScriptCore through the test-only dependency on `WPTSubtests`; the ratchet checks that each file it runs is in `filesRun`.
Each file is counted in one global scope; a file the counter finds no subtest in counts one; a lower bound (markup-built subtests, or a loop over the stand-in DOM that `WPTSubtests` cuts off) is reported as it is.
The row went from 767 of 767 to 767 of about 5,200, which is what is left to do.
Rejected: counting only the files whose cases are data, which would mark the row done with most of the suite unrun.
`old-tests`, the `i18n/css3-selectors-lang-*` files, and the pages Style's `SelectorsPageTests` runs are left out (`foldersStyleReports`): Style runs them through the cascade and reports them in its own row, and counting them here too would count them twice.
