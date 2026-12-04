# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- Added `SelectorSpecificity`, `ComplexSelector.specificity`, and `SelectorList.maximumSpecificity`.
- Added parsing fixtures ported from web-platform-tests `css/selectors/parsing/`, and fixtures written from the specifications.
- Added `serialization`, the CSSOM's "serialize a group of selectors".
- Added `SelectorParser`, parsing selector lists and relative selector lists from component values or text, with forgiving lists inside `:is()` and `:where()`.
- Added the selector representation: `SelectorList`, `ComplexSelector`, `CompoundSelector`, `TypeSelector`, `AttributeSelector`, `PseudoClass`, `ElementState`, `PseudoElement`, and `RelativeSelector`.
- Generated the Selectors package.
