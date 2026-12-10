# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- Added the grid properties to ComputedStyle: grid-template-columns and -rows, grid-auto-columns, -rows, and -flow, the grid line placements, and justify-items and justify-self.
- Added box-shadow and text-shadow to the computed style.
- Added gradients as background images: linear, radial, and conic, repeating or not, with their geometry kept symbolic.
- Added background-image, -position, -size, -repeat, -origin, and -clip as per-layer lists, and loaded images by URL on the styled tree.
- Added border-top-left-radius, border-top-right-radius, border-bottom-right-radius, and border-bottom-left-radius to the computed style.
- Added text-decoration-line, -color, -style, -thickness, and text-underline-offset to the computed style.
- Added the flex and box alignment properties to ComputedStyle: flex-direction, flex-wrap, flex-grow, flex-shrink, flex-basis, order, justify-content, align-items, align-self, align-content, row-gap, and column-gap.
- Added LengthPercentage.expression, a CalculationExpression for math functions with a percentage inside, such as min(50%, 300px).
- Added letter-spacing, word-spacing, tab-size, and line-break to ComputedStyle.
- Added replaced content to styled tree nodes: an image number and natural size, with an images fixture.
- Added `list-style-type` (`ListStyleType`: a counter style's name, a string, or `none`) and `list-style-position` (`ListStylePosition`), both inherited, for placing `::marker` boxes.
- Added JSON fixtures of styled trees in `Tests/Fixtures/`: `every-property`, `generated-content`, `headings-and-paragraphs`, `mixed-inline`, `nested-blocks`.
- Added `StyledTree`, `StyledNodeID`, `StyledNodeKind`, `StyledNodeOrigin`, and `PseudoElement`: the document as elements with computed styles and runs of text.
- Added `ComputedStyle` and `StyleProperty`: 56 longhand properties with their initial values and whether they inherit.
- Added the value types of those properties, from `LengthPercentage` and `Display` to `ZIndex`.
- Generated the StyleOutput package.
