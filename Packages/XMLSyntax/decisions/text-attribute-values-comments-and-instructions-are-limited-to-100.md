# Text, attribute values, comments, and instructions are limited to 100 MB each

One text run, attribute value, comment, CDATA section, or processing instruction longer than 100,000,000 bytes of UTF-8 is a fatal error.
libxml2 allows 10,000,000 bytes by default (`XML_MAX_TEXT_LENGTH`) and 1,000,000,000 with `XML_PARSE_HUGE` (`XML_MAX_HUGE_LENGTH`); expat has no limit.
10 MB is too small for SVG documents that inline large images as base64 `data:` URLs in an attribute, and 1 GB lets one value exhaust a phone's memory.
100 MB sits between them: it bounds what one node can cost while accepting the largest documents seen in practice.
