# A directory not run yet is one record, and each spec's rows share its name

What is not run of a directory is reported as one record per directory (`WPTDirectoryCases`), next to the ratchet's record per folder; the site's tree adds a directory's record to the records of the folders inside it.
Rejected: a record per test file, as Style and Layout report theirs, which for `css/CSS2` alone would be about 8,600 files to commit.
The rows are named by spec ("wpt CSS2", "wpt css-flexbox"), not "wpt css reftests", so the site shows each spec once, adding up what Layout and Style report of the same directory.
