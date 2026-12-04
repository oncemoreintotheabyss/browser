# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- Added `list-style-type` (`ListStyleType`: a counter style's name, a string, or `none`) and `list-style-position` (`ListStylePosition`), both inherited, for placing `::marker` boxes.
- Added JSON fixtures of styled trees in `Tests/Fixtures/`: `every-property`, `generated-content`, `headings-and-paragraphs`, `mixed-inline`, `nested-blocks`.
- Added `StyledTree`, `StyledNodeID`, `StyledNodeKind`, `StyledNodeOrigin`, and `PseudoElement`: the document as elements with computed styles and runs of text.
- Added `ComputedStyle` and `StyleProperty`: 56 longhand properties with their initial values and whether they inherit.
- Added the value types of those properties, from `LengthPercentage` and `Display` to `ZIndex`.
- Generated the StyleOutput package.
