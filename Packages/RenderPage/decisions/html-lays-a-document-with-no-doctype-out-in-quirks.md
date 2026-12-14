# `--html` lays a document with no doctype out in quirks mode (issue 1131); limited-quirks mode has none of Layout's quirks, so it lays out as no-quirks

A styled tree read from JSON does not carry its document's mode and is laid out in no-quirks mode.
The reftest runner still lays out `styledTree(ofHTMLFile:)` without images, so in no-quirks mode: moving it to `styledPage` draws images too, which turned `containing-block-030.xht` from passing to failing, a measurement change of its own, #1258 (every page it runs has a doctype).
