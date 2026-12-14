# The `wpt encoding` row's upstream total is the whole `encoding` directory (issue 583)

`WPTFilesRun` lists the upstream files the ratchets run, each counted as its cases; every ratchet checks that its file is listed.
Every other test file is reported as not run yet with its subtests, counted by running it in JavaScriptCore through the test-only dependency on `WPTSubtests`.
Most of them are the legacy encoders' form and `href` tests (about 767,000 subtests), which this package, having only decoders, cannot pass, so the row fell from 372,154 of 372,154 to 372,154 of about 1,140,000.
Each file is counted in one global scope; a file the counter finds no subtest in counts one; a lower bound (`idlharness.any.js`) is reported as it is.
Rejected: leaving the encoders out of the row because no encoder exists yet, which is exactly what the total should show.
The five files about decoding a document (BOM handling, sniffing, UTF-32) are left out: DocumentLoader ports them and reports them in its own row, and the area should count each file once.
