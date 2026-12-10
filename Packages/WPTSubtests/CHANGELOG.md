# Changelog

Do not edit by hand. Add an entry with `script/changelog-add` from this folder; `script/changelog-collect` moves entries here, newest first.

## Unreleased

- WPTSubtests reads a test page in UTF-16 when its byte order mark says so.
- WPTSubtests stops a loop over the stand-in DOM after a million reads, and counts the file as a lower bound.
- Added WPTTestDirectory, which finds a web-platform-tests directory's test files as WPT's manifest does and counts each one's subtests.
- Added WPTSubtests, which counts the subtests of a web-platform-tests file by running it in JavaScriptCore with a stand-in harness.
- Generated the WPTSubtests package.
