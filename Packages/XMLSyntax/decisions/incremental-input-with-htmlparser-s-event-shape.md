# Incremental input, with HTMLParser's event shape

XMLSyntax takes bytes as they arrive and hands out tree-construction events, so a large or slow response parses as it comes in.
The events have the shape of HTMLParser's: a consumer pulls one at a time, nodes are named by ids handed out in increasing order, and nothing touches a DOM, so DocumentParser drives both parsers alike.
The HTML Standard's XML parser hooks come through the same events: a script element's end runs its script, and `document.write()` in an XML document is an error.
The events are XMLSyntax's own types, not HTMLParser's: XML elements can be in any namespace and are never moved or foster-parented, so `HTMLNamespace` and `HTMLInsertionPoint` do not fit, and sharing them would make XMLSyntax depend on HTMLParser.
CDATA sections are their own event, since the DOM keeps them as `CDATASection` nodes.
Rejected: a callback (SAX) interface, which makes pausing for a script awkward and does not match HTMLParser.
