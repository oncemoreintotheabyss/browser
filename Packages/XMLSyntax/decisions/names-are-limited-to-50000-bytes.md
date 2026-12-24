# Names are limited to 50000 bytes

An element, attribute, entity, or processing instruction target name longer than 50000 bytes of UTF-8 is a fatal error.
The number is libxml2's `XML_MAX_NAME_LENGTH` (`parserInternals.h`), which Chromium and WebKit run with; expat has no limit.
Matching it means XMLSyntax rejects no name those engines accept.
