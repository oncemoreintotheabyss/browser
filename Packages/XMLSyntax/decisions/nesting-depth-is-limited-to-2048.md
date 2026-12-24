# Nesting depth is limited to 2048

An element nested deeper than 2048 open elements is a fatal error.
libxml2, which Chromium and WebKit use for XML, stops at 256 by default and at 2048 with `XML_PARSE_HUGE` (`parser.c`, `maxDepth`); expat, which Firefox uses, has no limit of its own.
2048 never rejects a document libxml2 accepts in either mode, and real XHTML and SVG documents stay far below it.
The parser keeps its stack of open elements in an array, not in recursion, so the limit bounds memory and the cost of later tree walks, not the call stack.
