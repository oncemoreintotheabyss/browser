# A paragraph is spans with one style, and lines are fitted first-fit

`Paragraph` is the text of one inline formatting context as spans, each with its own `FontRequest`, and one `ParagraphStyle` for all of it.
CSS lets `white-space`, `word-break`, and the rest differ per inline box; one style per paragraph is what block-level text needs first, and per-span styles can be added to `TextSpan` without changing the shape of the output.
Collapsing white space is the caller's: the text is taken as already collapsed, and a line feed still in it always forces a break, which is also how to write `<br>`.

Lines are chosen first-fit: each line takes everything up to the last break opportunity that fits.
Widths for that come from shaping each item whole once (`AdvanceTable`, charging each cluster's advance to its first code unit), and each line is then shaped again from its own items, so a line that ends inside an item gets that item's halves shaped apart.
Spaces and tabs at the end of a line hang (not counted in `width`, reported as `trailingWhitespaceWidth`) except in `white-space: pre`.
Rejected: Knuth–Plass optimal breaking (no browser does it for `text-wrap: wrap`); `CTTypesetterSuggestLineBreak` (CoreText's opportunities, not CSS's).

Itemization splits at bidi level, span, and script changes.
A character of no script of its own (Common or Inherited: spaces, punctuation, digits, marks) takes the script before it, or the first after it at the start.
Rejected: matching paired punctuation to its opening script as UAX #24's informative extension describes; a space between Hebrew and Latin text may therefore be its own run, which costs nothing visible.
