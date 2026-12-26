# The wpt css-grid row counts the rest of its directory in the ratchet's record

(issue 878).
`CheckLayoutRatchet` with `countsTheRest` adds the cases of every other test file of `css/css-grid` to its own cases, by WPTSubtests' `WPTDirectoryCases`, each skipped as not run yet, so the row has one record that measures the whole directory.
Its reftests are among them, since RenderPage does not run this directory yet.
Rejected: a separate not-run-yet test as `css/css-flexbox` has, since its records cannot have the directory's path, which the ratchet's record has, so it needs a record per subfolder and per file directly in the directory, 84 files for this one.
