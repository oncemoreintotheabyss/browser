# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- Reported upstream totals for the html5lib tree-construction suite.
- `parseDocument(_:isScriptingEnabled:scripts:)` pauses after each `</script>` for a `ScriptElementHandling` to run the script, with the tree and the start tag's line.
- The tree-construction ratchet reports to the repo's conformance report.
- Template contents come from the DOM, owned by an inert template document; the side table is gone. Processing instructions use the DOM's non-throwing parser entry point.

- Added `script/benchmark`, which measures parsing a large document into the DOM in a release build.

- Serialized HTML fragments from the DOM, tested by round-tripping the tree-construction suite.

- Ran the html5lib tree-construction tests through the real DOM, with an expected-failure ratchet.
- Wrote trees in the html5lib tree-construction format.
- Parsed fragments into an element, as setting `innerHTML` does.
- Copied the selected option into `selectedcontent` while parsing.
- Associated form controls with their form while parsing.
- Parsed whole HTML documents into a `DOMTree`, with template contents in a side table.
- Generated the DocumentParser package.
