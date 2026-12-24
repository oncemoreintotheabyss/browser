# The suite's catalogs are read with Foundation in the tests

The test target reads the W3C suite's catalog files (the `TEST` elements listing each case) with Foundation's `XMLParser`.
The catalogs are trusted, fixed files of the pinned suite, and XMLSyntax cannot read them yet.
The parser itself never uses Foundation's XML support (see the decision on writing our own); once XMLSyntax parses documents, the tests read the catalogs with it instead.
