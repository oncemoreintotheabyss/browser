# DocumentParser reports the `innerHTML` pages of `parsing-html-fragments`

(issue 1090): `tokenizer-modes-001.html` and the three `fragment-parse-form-*` pages are fragment parses, which DocumentParser runs under the same row, so `WPTNotRunYetTests.reportedByDocumentParser` leaves them out here.
Rejected: reporting them here too, which counted their subtests twice.
