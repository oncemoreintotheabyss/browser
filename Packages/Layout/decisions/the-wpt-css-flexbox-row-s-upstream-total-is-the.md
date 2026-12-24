# The "wpt css-flexbox" row's upstream total is the whole `css/css-flexbox` directory

(issue 579).
The check-layout pages count one each, as the ratchet runs them, and `WPTNotRunYetTests` skips every subtest of every other test file, the subtests found in JavaScriptCore by `WPTSubtestCases` through the test-only dependency on `WPTSubtests`; the bootstrap fetches `common` and `resources` for it.
The row went from 54 of 151 to 54 of about 2,600.
The directory's reftests are left out (issue 1302): RenderPage runs every one of them and reports them in its own "wpt css-flexbox" row (named "wpt css reftests" until #905), picking them with the same `WPTTestDirectory` and `kind()`, so the two rows cover the directory once between them.
Rejected: counting each check-layout page's checks as upstream's subtests, which would change the unit the ratchet passes and fails pages in.
