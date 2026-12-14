# Line breaking properties are set on inline boxes and inherited

`InlineBox` has optional `whiteSpace`, `wordBreak`, `overflowWrap`, and `lineBreak`; nil inherits from the enclosing box, and outermost boxes from `ParagraphStyle`.
Text takes its innermost box's values (`BreakingStyles`).
This is where CSS puts them: they apply to inline boxes, and a text node has no style of its own but its parent's.
Rejected: the same properties on `TextSpan` (two places to say one thing, and the nearest common ancestor of two spans, which CSS Text 3 §5.5 asks for, would still need the boxes).

Which box decides at a break, by CSS Text 3 §5.5: after a space or tab, the box that holds it; between two other characters, their nearest common ancestor (the innermost box holding both spans, or the paragraph).
The spec leaves which box's `line-break`, `word-break`, and `overflow-wrap` decide at a boundary undefined; here `word-break` and `line-break: strict` act per character (they change a character's class), and `line-break: anywhere` and `overflow-wrap` take the nearest common ancestor's, like `white-space`.
Whether a trailing space hangs is the space's own box's `white-space`.

`white-space: break-spaces` is a new `WhiteSpace` case: a break after every space and tab, even between two (but not before a forced break), and spaces and tabs never hang.
Adding a case to a public enum would break an exhaustive `switch` elsewhere; Layout has none over this type (checked on main).
Rejected: switching to CSS Text 4's longhands (`white-space-collapse` and `text-wrap-mode`): collapsing is the caller's, so only wrapping and hanging matter here, which this enum already says; the `WhiteSpace` doc gives the mapping.
Not done: `pre-wrap`'s conditional hanging before a forced break (spaces hang unconditionally), and other space separators (U+3000 and the like) hanging.
