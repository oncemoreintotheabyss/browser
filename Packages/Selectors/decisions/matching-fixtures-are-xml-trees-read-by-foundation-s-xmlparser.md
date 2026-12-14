# Matching fixtures are XML trees read by Foundation's `XMLParser`

The trees are real markup in real files, namespaces included, and an HTML document is written as XHTML and built as an HTML document.
Rejected: depending on `HTMLParser` to read wpt's HTML as it is, which would tie this package's tests to tree construction that is still being built; and describing trees in JSON, which nobody can read.
