# The Sanitizer configuration is this package's, and sanitizing is the HTML parser's

(issue 2675).
The HTML Standard now sanitizes while it parses: tree construction asks its "parser sanitizer configuration" what to do with each element, attribute, comment, and processing instruction, so the walk over the tree is the HTML parser's (#3189), not this package's.
This package holds the configuration as data, `SanitizerConfig`, with every algorithm that reads or changes it: canonicalizing, validity, the `Sanitizer` methods, `get()`, "remove unsafe", the built-in lists, and the questions the parser asks (`action(forElement:namespace:)`, `allowsAttribute`, `allowsComments`, `allowsProcessingInstruction(target:)`).
It depends on no DOM and no parser, so it stays a leaf beside CSP; the page glue hands the parser a configuration through a protocol of the parser's.
Rejected: a sanitize algorithm here that walks a parsed fragment over a small tree protocol, as the earlier WICG draft had it, since it builds different trees from the parser's (text either side of a removed element does not coalesce) and would be a second implementation once the parser sanitizes.
Rejected: the configuration in JavaScriptCoreEngine's bindings, as the Trusted Types API is, since the parser needs it too and the next script engine would need it again.
A custom data attribute is any `data-` name in no namespace, as the attribute check reads it, without the XML-compatible-name rule, which would need a dependency for no case a test checks.
The event handler content attributes "remove unsafe" removes are HTML's `GlobalEventHandlers` and `WindowEventHandlers` and the handlers other specifications add for documents and elements, since the standard leaves the list to the browser.
