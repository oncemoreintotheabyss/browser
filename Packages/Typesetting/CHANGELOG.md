# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- Added `FontMetrics` and `FontResolver.metrics(of:)`: ascent, descent, line gap, x-height, cap height, underline, units per em, and the `line-height: normal` rule.
- Added font resolution: `FontRequest`, `FontFamily`, `GenericFontFamily`, `FontStyle`, and `FontResolver`, which follows the CSS font matching algorithm over the installed fonts and answers with `ResolvedFont`.
- Generated the Typesetting package.
