# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- The Selectors conformance row counts the whole css/selectors directory, with the files not run yet.
- The conformance ratchet writes its counts, one result per upstream file, for the repo's conformance report.
- Ported web-platform-tests `css/selectors/nth-child-large-anplusb-clamp.html`, now that `CSSAnPlusB` clamps.
- Ported more of web-platform-tests `css/selectors`: the structural pseudo-classes, `:is()` and `:where()` queries and error recovery, attribute and class escapes, attribute value case in SVG and XHTML, XML class selectors, and selector specificity.
- Ported the web-platform-tests `:lang()` tests: `css/selectors/i18n/css3-selectors-lang-*.html`, `lang-pseudo-class-empty-attribute.xhtml`, and `selectors-4/lang-singleton-subtag-matching.html`.
- Added `:state()` (`PseudoClass.customState`, `SelectorTree.hasCustomState`) and the host-state pseudo-classes the HTML Standard defines: `:autofill`, `:modal`, `:open`, `:popover-open`, `:user-valid`, `:user-invalid`, `:in-range`, `:out-of-range`, and the media element states.
- Added `script/benchmark`, timing matching against a large `DOMTree` with and without bucket keys.
- Added `SelectorBucketKey` and `ComplexSelector.bucketKey`, the fast-reject data for bucketing rules.
- Added `parseNestedSelectorList`, `replacingNestingSelector(with:)`, and `containsNestingSelector`, for CSS Nesting.
- Added a conformance ratchet over web-platform-tests `css/selectors/attribute-selectors/attribute-case/`, run from the pinned checkout.
- Changed `SelectorTree.attributes(_:of:)` to `namespacedAttributes(_:of:)`, so that `[*|name]` applies HTML's case rules only to the attribute in no namespace.
- Added matching fixtures: trees as XML with the elements each selector matches, ported from web-platform-tests and written from the specifications, run against the real `DOMTree`.
- Added `SelectorMatcher`, matching selectors against any `SelectorTree`, including `:has()`, `:nth-child(An+B of S)`, `:lang()`, `:dir()`, and `:scope`.
- Added `SelectorTree`, the protocol a tree conforms to, and `Directionality`.
- Added `SelectorSpecificity`, `ComplexSelector.specificity`, and `SelectorList.maximumSpecificity`.
- Added parsing fixtures ported from web-platform-tests `css/selectors/parsing/`, and fixtures written from the specifications.
- Added `serialization`, the CSSOM's "serialize a group of selectors".
- Added `SelectorParser`, parsing selector lists and relative selector lists from component values or text, with forgiving lists inside `:is()` and `:where()`.
- Added the selector representation: `SelectorList`, `ComplexSelector`, `CompoundSelector`, `TypeSelector`, `AttributeSelector`, `PseudoClass`, `ElementState`, `PseudoElement`, and `RelativeSelector`.
- Generated the Selectors package.
