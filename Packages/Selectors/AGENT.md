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
- `SelectorTree`: the protocol a tree conforms to so that selectors can be matched against it. Elements only: parent, previous and next sibling, first child, `isRoot`, `isEmpty`, local name, namespace, ID, class test, attribute lookup (by namespace, and in any namespace), whether the element is an HTML element in an HTML document, quirks mode, and what only the host knows: `hasState`, `language`, `directionality` (`Directionality`).
- `SelectorMatcher<Tree>`: created with a tree and an optional `scope` element; `matches(_:_:)` for a `SelectorList` or a `ComplexSelector`, `matchesOriginatingElement(_:_:)` for a selector with a pseudo-element, and `specificity(of:matching:)` for the most specific selector of a list that matches.

Consumed: `CSSParser`, for component values, `CSSAnPlusB`, and `CSSSerialization`. The tests also use `DOM`, to prove `SelectorTree` against the real tree; the library does not.

### What the Style package should know

- Conform the real tree in a library by copying `Tests/SelectorsTests/DOMSelectorTree.swift`, and make the type and its methods `public` and `@inlinable`. The matcher is generic and `@inlinable`, so it is specialized for the conformer; an `any SelectorTree` would undo that. The conformer's long-term home is the package that owns both a `DOMTree` and the state of its elements (hover, focus, form controls, links): Style, or a Document package below it. It cannot be `DOM`, which must not know selectors, nor this package, which must not know `DOM`.
- Create one `SelectorMatcher` per pass and do not keep it across a change to the tree: it holds the tree by value.
- `matches` is false for a selector with a pseudo-element. For `::before` rules ask `matchesOriginatingElement` and read `ComplexSelector.pseudoElement`. The pseudo-classes after a pseudo-element (`::selection:hover`) are data for Style; the matcher does not look at them. An unknown `::-webkit-` pseudo-element must match nothing.
- A style rule's specificity for an element is `specificity(of:matching:)`, or `ComplexSelector.specificity` of each selector kept next to the rule. Specificity is computed on every call.
- Nothing is cached: `:nth-child()` counts siblings each time and `:has()` walks the subtree for each anchor. Bloom filters, nth-index caches, and invalidation sets are Style's to add on top.

## Conformance

"Done" is defined by web-platform-tests, folder `css/selectors`. Those tests are JavaScript against the DOM and CSSOM, and nothing in this repo can run them yet, so there is no ratchet to keep for this package. Until there is one:

- `script/bootstrap` fetches `css/selectors` at a pinned commit to `Suites/wpt`, for reading.
- Cases are ported by hand into fixture files. Each ported file names the wpt file and commit it came from.
- A ported case that this package deliberately does not satisfy carries a `deviation` with the reason, and the test fails if such a case starts passing. That is the nearest thing to a ratchet here: the list of deviations can only shrink.
- When the Bindings package can run wpt, the ratchet (expected failures per upstream file) belongs with whatever runs `querySelector` and `selectorText`; decide then.

`CSSParser`'s css-parsing-tests suite has nothing for selectors: its files cover component values, declarations, rules, An+B, and colors.

The fixtures, all under `Tests/Fixtures/`:

- `Parsing/`: JSON files of selector lists that are valid, with their serialization, or invalid. The `parse-*.json` and `invalid-pseudos.json` files are ports of the files of the same name in wpt `css/selectors/parsing/`; the others are written here from the specifications, and say which sections.
- `Matching/`: pairs of `<name>.json`, selectors with the IDs of the elements they match, and `<name>.xml`, the tree. The tree is read by Foundation's `XMLParser` into a real `DOMTree` and matched through `DOMSelectorTree`. A case stands for a `querySelectorAll()`, `querySelector()`, `matches()`, or `closest()` call, or for a style rule. Each file's `source` says which wpt files it ports and what was changed to make them a tree and a list; files without a `commit` are written here.
- `Specificity/`: JSON files of selectors with their specificity. `wpt.json` holds the selectors of wpt's specificity tests, which observe specificity through the cascade; the expected values there were worked out by hand from section 15.
- `Structure/`: pairs of `<name>.css` and `<name>.parsed`, a selector list and what Swift's `dump` prints for the parsed result. `SELECTORS_RECORD_FIXTURES=1 script/test` records the `.parsed` file of a new fixture; read it before committing it.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **Matching fixtures are XML trees read by Foundation's `XMLParser`.** The trees are real markup in real files, namespaces included, and an HTML document is written as XHTML and built as an HTML document. Rejected: depending on `HTMLParser` to read wpt's HTML as it is, which would tie this package's tests to tree construction that is still being built; and describing trees in JSON, which nobody can read.
- **The `DOMTree` conformer is a wrapper in the tests, `DOMSelectorTree`.** The library must not depend on `DOM`, and `DOM` must not know selectors, so the conformance belongs to whoever owns both: see "What the Style package should know". A wrapper, not an extension of `DOMTree`, because the host state needs somewhere to live and a retroactive conformance could be declared twice.
- **Names and values are compared code point for code point, not with Swift's `==`.** Selectors compares with "identical to". Swift's string equality is canonical equivalence, which calls the Kelvin sign equal to `K` and U+00C4 equal to `A` with a combining diaeresis; wpt tests both. Local names, IDs, and attribute values are compared as UTF-8 here. Classes are compared by the conformer (`hasClass`), so that is the conformer's to get right.
- **`:lang()` is matched here, by RFC 4647 extended filtering, from the language the tree reports.** The host knows an element's content language; the filtering is the specification's and the same for every host. Not done: canonicalizing tags and ranges and converting them to extlang form first (RFC 5646, section 4.5), which needs the language subtag registry. A subtag that is not one to eight ASCII letters or digits makes a tag or range match nothing.
- **HTML's list of attributes with case-insensitive values is in the library.** It is a fixed list in the HTML Standard about how selectors match, the same for every host, so the protocol only says whether an element is an HTML element in an HTML document. Rejected: a protocol requirement per attribute, which every conformer would implement with the same table.
- **`:scope` and an unreplaced `&` take one optional element.** Without it they represent the document's root element, as the specifications say. A virtual scoping root (a document fragment or shadow root, section 8.4) is not supported: `SelectorMatcher.scope` is an element. Inside `:has()`, `:scope` is still the matcher's scope and not the anchor, which is what wpt expects.
- **A selector with a pseudo-element matches no element; `matchesOriginatingElement` ignores the pseudo-element.** `querySelector("div::before")` must find nothing, and Style must find the `div`. Two entry points say which is meant. Rejected: one `matches` that silently ignored the pseudo-element.
- **`:has()` tries every element its subject could be, and caches nothing.** A relative selector is matched right to left from each candidate, with one extra check at its left end: that the first compound selector is related to the anchor by the leading combinator. Candidates are the anchor's descendants, or its following siblings and their descendants, narrowed to children or siblings when the selector is a single compound. Correct and simple; a page with `:has()` on many elements will want the ancestor filters browsers use, which belong with Style's invalidation.
- **`:nth-child()` counts siblings on every call.** No index cache: a cache needs to know when the tree changes, which the matcher does not.
- **Complex selectors are matched with four outcomes, not two.** `matched`, `mismatched`, `noSiblingMatches`, and `noCandidateMatches`, after the scheme WebKit and Blink use: when a failure is about the ancestors of an element, the loop over its siblings stops, and when it is about nothing left to try, the loop over ancestors stops. Without it `a b c d` backtracks exponentially on deep trees.
- **`:empty` is asked of the tree whole, as `isEmpty`.** Emptiness depends on text nodes, and the protocol speaks of elements only. Rejected: first and last child reads that return any node, which would bring node kinds and text into the protocol for one pseudo-class. Whether white space counts as text is the conformer's decision: Level 4 says it does not, no browser agrees, and wpt expects the old behavior, so `DOMSelectorTree` counts it.
- **The tree protocol is elements only, with an associated `Element` type.** Sibling and child reads skip other nodes inside the conformer, where the node kinds are known. The matcher is generic over the tree and every matching function is `@inlinable`, so a conformer's reads are direct, inlinable calls in the hot loop even across modules. Rejected: an existential (`any SelectorTree`), which makes each read a dynamic call; and closures for the reads, the same cost with more to set up.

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
