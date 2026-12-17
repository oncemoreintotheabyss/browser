# Results are committed and every run writes them

Each row's record is committed in the package's `Tests/ConformanceResults/`, so `main` always has current numbers and the conformance site (issue 1708) only has to read them; publishing them after a run on macOS left the site days behind.
A check writes the record before comparing it with the committed one, and fails when they differ, so the fix is to commit the file the run left, with no second run.
Rejected: only `CONFORMANCE_RATCHET=record` writing it, as with the expected-failure lists, because a count can change with no list changing (a skipped case that now passes) and a second run with a switch is busywork.
A row with no committed record is a problem only in strict mode (CI), so a new row's first local run writes its file without failing.
