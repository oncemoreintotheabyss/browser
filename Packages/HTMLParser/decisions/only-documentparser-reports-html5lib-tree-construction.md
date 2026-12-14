# Only `DocumentParser` reports "html5lib tree construction"

Both packages ran the same suite under one row name, so the report added them together and counted every run twice.
`DocumentParser` builds a real DOM, which is what the suite tests, so its numbers are the row; this package keeps its ratchet as a test.
Rejected: two rows with different names, which shows one suite twice.
