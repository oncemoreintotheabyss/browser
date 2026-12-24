# Strict XML 1.0 and Namespaces, fatal at the first error

XMLSyntax parses XML 1.0 (Fifth Edition) and Namespaces in XML 1.0 (Third Edition).
A well-formedness or namespace error is fatal: parsing stops at the first one and reports it with its line, column, and byte offset.
It never recovers and never guesses; what the document becomes on error is the HTML Standard's "XML parser" section's business, done by DocumentParser.
Namespace processing is always on, as in browsers, so the W3C suite's tests marked `NAMESPACE="no"` are not supported.
The fifth edition's rules replace earlier editions', so tests that apply only to editions one to four (an `EDITION` without 5) are not supported.
Rejected: a recover mode, which is where lenient parsers accumulate their bugs, and which no browser offers for XML.
