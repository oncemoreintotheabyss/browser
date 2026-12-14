# The "wpt mimesniff" row's upstream total is the whole `mimesniff` directory

(issue 580).
The data files' cases and the hand-ported sniffing files all report under it.
`WPTNotRunYetTests` reports every test file no ratchet runs as not run yet with its subtests counted by `WPTSubtests` (a test-only dependency); at the pinned commit there are none, but a newer pin's new files land there.
The ported files' upstream totals are counted the same way, so `mislabeled-binary-resource.tentative.window.js` is 3 run of 4.
The data files' cases and `parsing.any.js` count the same cases twice; that inflates the total, but the row cannot show ✅ until `parsing.any.js` runs, which is the point.
When it does, drop the data files from the row.
`mime-groups.json` has no upstream test file and stays in the row as data.
Rejected: one row per folder, where a data folder could show ✅ with most of the spec's tests never run.
`fetch/content-type/resources` is the Fetch Standard's data; Fetch reports it (issue 1253).
