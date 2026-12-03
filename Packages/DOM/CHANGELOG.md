# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- Added element attributes: `Attribute`, and getting, setting, and removing by qualified name or by namespace and local name.
- Added `DOMTree`, `NodeID`, and `NodeKind`, with creation of documents, doctypes, document fragments, elements, text, comments, CDATA sections, and processing instructions, including the standard's name validation and namespace checks.
- Chose the storage design for the node tree, an arena of rows with 32-bit links, and recorded it with benchmark numbers in `AGENT.md`.
- Added `script/benchmark`, which compares candidate storage designs for the node tree.
- Fetch web-platform-tests `dom/` in `script/bootstrap`, for porting test cases by hand.
- Generated the DOM package.
