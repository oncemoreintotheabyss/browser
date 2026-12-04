# Selectors

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

This package implements [Selectors Level 4](https://drafts.csswg.org/selectors-4/): parsing a selector from the component values `CSSParser` leaves a style rule's prelude as, a plain-data representation of it, its serialization, its specificity, and deciding whether an element of any tree matches it.
It also carries the nesting selector `&` of [CSS Nesting](https://drafts.csswg.org/css-nesting-1/) as data.

It does not know what a stylesheet or a rule is, what a pseudo-element renders as, or whether an element is hovered, checked, or a link: those belong to the Style package and to the host.
It does not depend on the `DOM` package; it reaches a tree through a protocol.

Not supported, and so invalid when parsed: shadow tree selectors (`:host`, `:host()`, `:host-context()`, `::slotted()`, `::part()`), the column combinator `||`, sub-pseudo-elements (`::before::marker`), and every pseudo-class and pseudo-element not listed under Contract.

## Contract

Exposed, all `Sendable`, `Hashable` plain data:

- `SelectorList`: complex selectors, any one of which may match. `ComplexSelector`: `compounds` in source order, the `combinators` between them, and an optional `pseudoElement`. `SelectorCombinator`. `RelativeSelector`: a leading combinator and a complex selector, for `:has()` and nested style rules.
- `CompoundSelector`: an optional `typeSelector`, then `subclassSelectors` (`SubclassSelector`: ID, class, attribute, pseudo-class, nesting selector), and `implicitNamespace` for the default namespace.
- `TypeSelector`, `SelectorNamespace`, `SelectorName` (a name and its ASCII lowercase form), `AttributeSelector` with its `Matcher`, `CaseSensitivity`, and `Comparison`.
- `PseudoClass`: the tree-structural pseudo-classes, `:is()` (as `matchesAny`), `:where()`, `:not()`, `:has()`, `:lang()`, `:dir()`, `:scope`, and `state(ElementState)` for the ones only the host can answer. `ElementState` lists those; its raw value is the CSS name.
- `PseudoElement` and `PseudoElementSelector`: `::before`, `::after`, `::first-line`, `::first-letter`, `::marker`, `::placeholder`, `::selection`, and unknown `::-webkit-` names.
- `SelectorParser`: created with the `SelectorNamespaces` a stylesheet declares; `parseSelectorList` and `parseRelativeSelectorList` each take component values or text and return `nil` for an invalid selector.
- `serialization` on `SelectorList`, `ComplexSelector`, and `RelativeSelector`: the CSSOM's "serialize a group of selectors".
- `SelectorSpecificity`: `identifiers`, `classes`, `types` (the specification's A, B, C), `Comparable`. `ComplexSelector.specificity` computes it; `SelectorList.maximumSpecificity` is what `:is()` uses, not what a style rule uses.

Consumed: `CSSParser`, for component values, `CSSAnPlusB`, and `CSSSerialization`.

## Conformance

"Done" is defined by web-platform-tests, folder `css/selectors`. Those tests are JavaScript against the DOM and CSSOM, and nothing in this repo can run them yet, so there is no ratchet to keep for this package. Until there is one:

- `script/bootstrap` fetches `css/selectors` at a pinned commit to `Suites/wpt`, for reading.
- Cases are ported by hand into fixture files. Each ported file names the wpt file and commit it came from.
- A ported case that this package deliberately does not satisfy carries a `deviation` with the reason, and the test fails if such a case starts passing. That is the nearest thing to a ratchet here: the list of deviations can only shrink.
- When the Bindings package can run wpt, the ratchet (expected failures per upstream file) belongs with whatever runs `querySelector` and `selectorText`; decide then.

`CSSParser`'s css-parsing-tests suite has nothing for selectors: its files cover component values, declarations, rules, An+B, and colors.

The fixtures, all under `Tests/Fixtures/`:

- `Parsing/`: JSON files of selector lists that are valid, with their serialization, or invalid. The `parse-*.json` and `invalid-pseudos.json` files are ports of the files of the same name in wpt `css/selectors/parsing/`; the others are written here from the specifications, and say which sections.
- `Specificity/`: JSON files of selectors with their specificity. `wpt.json` holds the selectors of wpt's specificity tests, which observe specificity through the cascade; the expected values there were worked out by hand from section 15.
- `Structure/`: pairs of `<name>.css` and `<name>.parsed`, a selector list and what Swift's `dump` prints for the parsed result. `SELECTORS_RECORD_FIXTURES=1 script/test` records the `.parsed` file of a new fixture; read it before committing it.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **Specificity is three unclamped `Int`s, computed on demand.** The specification allows clamping but does not ask for it, and three machine words are cheap to compare. `ComplexSelector.specificity` walks the selector each time, so Style should keep the result next to the rule. Rejected: storing it in `ComplexSelector`, which would make the plain data carry a derived value that every hand-built or edited selector has to keep right. The fields are named for what they count (`identifiers`, `classes`, `types`), because the specification's A, B, and C are too short for the lint rules and say less.
- **The nesting selector has zero specificity until it is replaced.** CSS Nesting gives `&` the specificity of the parent rule's selector list, "or zero if no such selector list exists". This package cannot see the parent rule, so `&` counts zero as parsed.

- **`:is()` is `PseudoClass.matchesAny`, and the selectors of `:nth-child(An+B of S)` are labeled `matching`.** The lint rules refuse identifiers shorter than three characters, which rules out `is` and `of`. "Matches-any" is the specification's own name for `:is()`.
- **An invalid item of a forgiving selector list is dropped.** Selectors Level 4, section 16.1, says to remove it, so `:is(a, :unknown)` is `:is(a)` afterwards. wpt expects browsers to keep the item's text for serialization (`:is(a, :unknown)` serializes unchanged), and CSS Nesting asks for that when the item contains `&`. Keeping it needs the source text, which component values do not carry. The affected wpt cases are marked as deviations.
- **A language range of `:lang()` serializes as an identifier when it can be written as one without escapes, and otherwise as a string.** The CSSOM says "as a string"; wpt and browsers write `:lang(en)`. The ranges are kept as plain strings, so `:lang("en")` also serializes as `:lang(en)`. Rejected: remembering whether each range was quoted, a second type for a distinction nothing uses.
- **A universal selector without a namespace prefix is not written back when the compound selector has anything else.** That is the CSSOM's rule (`*.a` serializes as `.a`); wpt accepts either. It stays in the parsed data as `typeSelector`, so a serialized list parses to one that serializes the same but need not be equal.
- **At most one pseudo-element per complex selector, kept on the `ComplexSelector`, not in a compound selector.** The compound selectors then describe the originating element and nothing else, so matching never has to step around a pseudo-element, and Style reads one optional field. Sub-pseudo-elements (`::before::marker`) are invalid, which section 3.6.4 allows for an implementation that does not support them. Only user action pseudo-classes and logical combinations of them may follow a pseudo-element (section 3.6.3).
- **`:has()` takes an unforgiving `<relative-selector-list>`.** That is the current draft and what wpt expects (`:has()` and `:has(.a, 123)` are invalid); earlier drafts made it forgiving.
- **Namespace prefixes are resolved while parsing.** A `SelectorNamespace` holds the namespace URI, and the prefix only for serialization, so a parsed selector can be matched without the stylesheet's `@namespace` rules. `*|name` without a default namespace is stored as the unprefixed form, which means the same and serializes as wpt expects (`*|*` as `*`). A compound selector without a type selector records the default namespace it is limited to in `implicitNamespace`; the subject of a selector inside `:is()`, `:where()`, and `:not()` is exempt, as section 4.2 says.
- **The representation follows the grammar.** A `CompoundSelector` is an optional type selector and then subclass selectors, so a type selector cannot be anywhere but first, and a `ComplexSelector` is two parallel arrays in source order. Rejected: one flat array of simple selectors and combinators, which makes invalid states representable; and storing the compounds right to left for the matcher, which makes the data read backwards for everyone else.
- **`SelectorName` keeps a name and its ASCII lowercase form.** HTML matches element and attribute names of HTML elements in HTML documents in lowercase and everything else exactly, so both are needed, and folding case per element per selector would be the matcher's hottest waste.
- **Host-dependent pseudo-classes are one case, `PseudoClass.state(ElementState)`.** The tree protocol then needs one method for all of them, and adding a state is adding an enum case with its CSS name as raw value.
- **Unknown names are invalid, with no case to hold them.** Section 3.9 makes a selector with an unknown pseudo-class or pseudo-element invalid. The one exception is appendix B: a pseudo-element starting with `-webkit-` that is not a function is valid and matches nothing, kept as `PseudoElement.unknownWebKit`.
- **Parse entry points return `nil` for an invalid selector, with no reason.** The specification's parse hooks return a selector or failure, and that is all Style needs to drop a rule. Add an error type when developer tools want to say why.
- **The parser reads component values, not tokens or text.** A style rule's prelude and the arguments of a functional pseudo-class are already component values, so the selector grammar is matched against them directly: an attribute selector is a `[]` block, `:is()` is a function, and commas at the top level are the only commas. Text is parsed by asking `CSSParser` for component values first. Rejected: `CSSParser`'s "parse a comma-separated list of component values", which drops the empty group after a trailing comma that makes `a,` invalid.
- **wpt is pinned to the same commit as the other packages.** The cache of suites is shared, so one copy serves all of them.
