# XMLSyntax is our own parser

XMLSyntax is an XML parser written here in Swift: a leaf package that turns bytes into tree-construction events, as HTMLParser does for HTML, and DocumentParser applies them to the DOM (#971, #990).
A browser needs a sliver of what general XML libraries do, and Swift removes most of the memory-safety class of bugs behind libxml2's CVE history.
Rejected: libxml2 directly, a large C attack surface on untrusted input whose maintenance has been shaky since 2025.
Rejected: Foundation's `XMLParser`, which is libxml2 underneath, behind an Objective-C delegate API that is awkward under strict concurrency and gives little control over limits and error positions.
Rejected: Foundation's `XMLDocument`, which is macOS only and builds Foundation's tree, not ours.
Rejected: XML5 and other lenient parsing, since browsers must treat a well-formedness error as fatal.
Prior art read for the design: Nokogiri's secure defaults (untrusted input, no network, no entity substitution from DTDs, libxml2's limits kept), Firefox's use of expat, Ladybird's own XML parser, and libxml2's CVE list as a checklist of attack classes for the hostile fixtures.
