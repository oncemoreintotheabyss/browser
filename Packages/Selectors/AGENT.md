# Selectors

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

This package implements [Selectors Level 4](https://drafts.csswg.org/selectors-4/): parsing a selector from the component values `CSSParser` leaves a style rule's prelude as, a plain-data representation of it, its serialization, its specificity, and deciding whether an element of any tree matches it.
It also carries the nesting selector `&` of [CSS Nesting](https://drafts.csswg.org/css-nesting-1/) as data.

It does not know what a stylesheet or a rule is, what a pseudo-element renders as, or whether an element is hovered, checked, or a link: those belong to the Style package and to the host.
It does not depend on the `DOM` package; it reaches a tree through a protocol.

The shadow tree selectors (`:host`, `:host()`, `:host-context()`, `::slotted()`, `::part()`) are parsed and serialized, and match nothing: no tree here has shadow trees yet.

Not supported, and so invalid when parsed: the column combinator `||`, sub-pseudo-elements other than one after `::part()` or `::slotted()` (`::before::marker`), and every pseudo-class and pseudo-element not listed under Contract.

## Contract

Exposed, all `Sendable`, `Hashable` plain data:

- `SelectorList`: complex selectors, any one of which may match, and for the argument of `:is()` and `:where()` the `forgivenSelectors` (`ForgivenSelector`: the text and position of an invalid item, kept for serialization).
  `ComplexSelector`: `compounds` in source order, the `combinators` between them, and an optional `pseudoElement`.
  `SelectorCombinator`.
  `RelativeSelector`: a leading combinator and a complex selector, for `:has()` and nested style rules.
- `CompoundSelector`: an optional `typeSelector`, then `subclassSelectors` (`SubclassSelector`: ID, class, class prefix (`.foo-*`, Selectors Level 5), attribute, pseudo-class, nesting selector), and `implicitNamespace` for the default namespace.
- `TypeSelector`, `SelectorNamespace`, `SelectorName` (a name and its ASCII lowercase form), `AttributeSelector` with its `Matcher`, `CaseSensitivity`, and `Comparison`.
- `PseudoClass`: the tree-structural pseudo-classes, `:is()` (as `matchesAny`), `:where()`, `:not()`, `:has()`, `:lang()`, `:dir()`, `:scope`, `heading(levels:)` for `:heading` and `:heading()`, `host` and `hostContext`, `state(ElementState)` for the ones only the host can answer, and `customState(String)` for HTML's `:state()`.
  `ElementState` lists the Selectors Level 4 and HTML Standard pseudo-classes only the host can answer; its raw value is the CSS name.
- `PseudoElement` and `PseudoElementSelector`: `::before`, `::after`, `::file-selector-button`, `::first-line`, `::first-letter`, `::marker`, `::part()`, `::placeholder`, `::selection`, `::slotted()`, and unknown `::-webkit-` names.
  `PseudoElementSelector.subPseudoElement` is the one after `::part()` or `::slotted()` (`::part(label)::before`).
- `SelectorParser`: created with the `SelectorNamespaces` a stylesheet declares and, so that forgiven items keep their text, the stylesheet's `source` text that component values' source ranges point into; `parseSelectorList` and `parseRelativeSelectorList` each take component values or text and return `nil` for an invalid selector.
- For CSS Nesting: `SelectorParser.parseNestedSelectorList` parses a nested style rule's prelude and returns it with `&` written out (`> .a` as `& > .a`); `SelectorList.replacingNestingSelector(with:)` replaces every `&` with `:is()` of the parent rule's selectors; `containsNestingSelector` says whether there is one.
- `serialization` on `SelectorList`, `ComplexSelector`, and `RelativeSelector`: the CSSOM's "serialize a group of selectors".
- `SelectorSpecificity`: `identifiers`, `classes`, `types` (the specification's A, B, C), `Comparable`.
  `ComplexSelector.specificity` computes it; `SelectorList.maximumSpecificity` is what `:is()` uses, not what a style rule uses.
- `SelectorBucketKey` and `ComplexSelector.bucketKey`: the ID, classes, and local name the selector's subject must have, for filing rules into buckets.
- `SelectorTree`: the protocol a tree conforms to so that selectors can be matched against it; its `Element` is `Hashable`, so that a matcher can remember what `:has()` answered for an anchor.
  Elements only: parent, previous and next sibling, first child, `isRoot`, `isEmpty`, local name, namespace, ID, class test, a class test by condition for class prefix selectors (its default answers `false`), attribute lookup (by namespace and local name, and by local name in every namespace), whether the element is an HTML element in an HTML document, quirks mode, and what only the host knows: `hasState`, `hasCustomState`, `language`, `directionality` (`Directionality`), and `headingLevel`, whose default reads `h1` to `h6` and knows no `headingoffset`.
- `SelectorMatcher<Tree>`: created with a tree and an optional `scope` element; `matches(_:_:)` for a `SelectorList` or a `ComplexSelector`, `matchesOriginatingElement(_:_:)` for a selector with a pseudo-element, and `specificity(of:matching:)` for the most specific selector of a list that matches.

Consumed: `CSSParser`, for component values, `CSSAnPlusB`, and `CSSSerialization`; and `Infra`, for ASCII case, ASCII case-insensitive matching, and "identical to".
The tests also use `DOM`, to prove `SelectorTree` against the real tree, `DocumentParser`, to parse wpt's pages, and `WPTSubtests`, to count wpt's subtests; the library does not.

### Tests

- `SelectorsTests` holds the unit tests: the fixtures, the benchmark, and the matcher's caches.
  `swift test --filter SelectorsTests` is the fast loop.
- `SelectorsConformanceTests` holds the wpt ratchets and what only they use: ConformanceRunner, `DocumentParser`, `WPTSubtests`, `WPTTestharness`, and JavaScriptCore.
- `SelectorsTestSupport`, a target that is not a product, holds `DOMSelectorTree`, which both use.

### What the Style package should know

- Conform the real tree in a library by copying `Tests/SelectorsTestSupport/DOMSelectorTree.swift`, already `public` and `@inlinable`.
  The matcher is generic and `@inlinable`, so it is specialized for the conformer; an `any SelectorTree` would undo that.
  The conformer's long-term home is the package that owns both a `DOMTree` and the state of its elements (hover, focus, form controls, links): Style, or a Document package below it.
  It cannot be `DOM`, which must not know selectors, nor this package, which must not know `DOM`.
- Create one `SelectorMatcher` per pass and do not keep it across a change to the tree: it holds the tree by value.
- `matches` is false for a selector with a pseudo-element.
  For `::before` rules ask `matchesOriginatingElement` and read `ComplexSelector.pseudoElement`.
  The pseudo-classes after a pseudo-element (`::selection:hover`) are data for Style; the matcher does not look at them.
  An unknown `::-webkit-` pseudo-element must match nothing, and so, until there are shadow trees, must `::part()` and `::slotted()`.
- A style rule's specificity for an element is `specificity(of:matching:)`, or `ComplexSelector.specificity` of each selector kept next to the rule.
  Specificity is computed on every call.
- For a nested style rule: `parseNestedSelectorList` on its prelude, then `replacingNestingSelector(with:)` with the parent rule's already resolved selectors, outermost rule first.
  Keep the unresolved list for serialization and the resolved one for matching and specificity.
- File each rule under its `ComplexSelector.bucketKey` (ID, else a class, else local name, else a catch-all) and match an element only against the buckets it can be in.
  The key's documentation says how case affects the keys.
- Nothing is cached: `:nth-child()` counts siblings each time and `:has()` walks the subtree for each anchor.
  Bloom filters, nth-index caches, and invalidation sets are Style's to add on top.

## Conformance

"Done" is defined by web-platform-tests, folder `css/selectors`.
Those tests are JavaScript against the DOM and CSSOM; the ones that only query the page run through `WPTTestharness`.
`script/bootstrap` fetches `css/selectors` at a pinned commit to `Suites/wpt`.
What is done with it:

- **Three upstream files are run as they are, under a ratchet.** `css/selectors/attribute-selectors/attribute-case/semantics.html`, `syntax.html`, and `cssom.html` keep their cases as JavaScript array literals of strings.
  `WPTAttributeCaseTests` reads the literals from the pinned checkout (`ScriptValue`) and does what each test's script does with a case, against a `DOMTree`, in the same three documents: HTML, HTML in quirks mode, and XML.
  The ratchet is `ConformanceRatchet`, on ConformanceRunner: the cases expected to fail are listed by name, one per line, in `Tests/ExpectedFailures/wpt/<path of the upstream file>.txt`; a file with no list has no expected failures, which is where all three stand.
  A case that fails without being listed fails the test, and so does a listed case that passes.
  `CONFORMANCE_RATCHET=tighten script/test` drops cases that now pass from the lists, and `CONFORMANCE_VERBOSE=1` prints each failure.
  Each file is a result under the name `wpt css/selectors` in the repo's conformance report; `WPTNotRunYetTests` reports every other file's subtests as skipped.
  Subtests are counted from scripts read only from the folders `script/bootstrap` fetches (`ConformanceRatchet.fetchedFolders`); a file whose helper lies outside them counts as a lower bound.
- **The 24 files of `css/selectors/parsing/` are run from the checkout, under the same ratchet.** Their subtests are calls to helpers with literal arguments: `css/support/parsing-testcommon.js`'s `test_valid_selector`, `test_valid_forgiving_selector`, and `test_invalid_selector`, and helpers two files declare (`parse-anplusb.html`'s, which `run_tests_on_anplusb_selector` calls with a pseudo-class name, and `parse-is-where.html`'s `assert_valid`).
  `TestScript` reads the calls without running the script, expanding calls to functions the script declares; `SelectorParsingCase` does what each helper does, with `SelectorParser` in place of `querySelector` and `insertRule`.
  `WPTSelectorParsingTests` checks that it found as many subtests as `WPTSubtestCounter` counts, and every named one.
  Not checked: `CSS.supports(selector(...))`.
  `parse-has-disallow-nesting-has-inside-has.html`, which also calls `matches()`, is run with the matching files below.
- **The matching files are run from the checkout, under the same ratchet.** `WPTSelectorMatchingTests.files` lists them: files that call `querySelector()`, `querySelectorAll()`, `matches()`, or `closest()` and read no computed style.
  Their scripts may change the page first (create, insert, and remove elements, set attributes) or run while it is still being parsed (`child-indexed-during-parse.html`): the matcher keeps nothing between calls, so there is nothing to invalidate.
  `WPTTestharness` runs each page as a browser would: parsed by `DocumentParser`, its scripts, inline and loaded, run in JavaScriptCore with the DOM bindings and upstream's `testharness.js`, and its selectors parsed and matched by this package (`PageSelectors`).
  A subtest `WPTSubtestCounter` counts beyond those the page registered (its script stopped first) fails, so a file's total does not shrink.
  `test_invalid_selector` needs `insertRule`, which the bindings do not have yet, so that subtest of `parse-has-disallow-nesting-has-inside-has.html` fails.
  The `:enabled` and `:disabled` subtests of `pseudo-enabled-disabled.html` that check every match pass with no match, since `DOMSelectorTree` knows no form control state, and so do the two of `selector-placeholder-shown-emptify-placeholder.html`, which check that `:placeholder-shown` does not match.
- **Everything else is ported by hand into fixture files.** Each ported file names the wpt file and commit it came from, and says what was changed to turn a page and a script into a tree and a list.
- A ported case that this package deliberately does not satisfy carries a `deviation` with the reason, and the test fails if such a case starts passing, so the list of deviations can only shrink.
- When the Bindings package can run wpt, the ratchet for the rest of `css/selectors` belongs with whatever runs `querySelector` and `selectorText`; decide then.
  Look for more upstream files whose cases are plain data before porting by hand: `ScriptValue` reads any `var name = [...]` of strings and arrays, and `TestScript` reads helper calls.

What is not ported, and why:

- `old-tests/css3-modsel-*.xml`, the CSS3 Selectors suite: each observes its selectors through the cascade (`getComputedStyle()` colors after several competing rules), with a dozen different assertion helpers.
  Porting them means working out each winning rule by hand; running them needs a cascade, which is Style's.
  They are the best next source of matching cases once Style can run them.
- Tests of restyling after dynamic changes (`invalidation/`), which read computed style, so Style runs and reports them and this row leaves the folder out; of focus, hover, and form state decided by the host (`focus-visible-*`, `user-valid`, `modal-pseudo-class`, `open-pseudo`), of shadow trees (`featureless-*`, `is-where-shadow`), reftests, and `.tentative` files.

`CSSParser`'s css-parsing-tests suite has nothing for selectors: its files cover component values, declarations, rules, An+B, and colors.

The fixtures, all under `Tests/Fixtures/`:

- `Parsing/`: JSON files of selector lists that are valid, with their serialization, or invalid: written here from the specifications, or ported from wpt files outside `parsing/`; each says its source.
  A `deviation` marks a case this package deliberately does not satisfy.
- `Matching/`: pairs of `<name>.json`, selectors with the IDs of the elements they match, and `<name>.xml`, the tree.
  The tree is read by Foundation's `XMLParser` into a real `DOMTree` and matched through `DOMSelectorTree`.
  A case stands for a `querySelectorAll()`, `querySelector()`, `matches()`, or `closest()` call, or for a style rule.
  Each file's `source` says which wpt files it ports and what was changed to make them a tree and a list; files without a `commit` are written here.
- `BucketKeys/`: JSON files of selectors with their bucket key.
- `Nesting/`: JSON files of a parent rule's selectors and a nested rule's prelude, with what the prelude serializes to once absolute and once resolved, and the resolved specificities.
- `Specificity/`: JSON files of selectors with their specificity.
  `wpt.json` holds the selectors of wpt's specificity tests, which observe specificity through the cascade; the expected values there were worked out by hand from section 15.
- `Structure/`: pairs of `<name>.css` and `<name>.parsed`, a selector list and what Swift's `dump` prints for the parsed result.
  `SELECTORS_RECORD_FIXTURES=1 script/test` records the `.parsed` file of a new fixture; read it before committing it.

## Benchmark

`script/benchmark` runs `MatchingBenchmark` in a release build.
It is not part of `script/test`: the suite is enabled only when the environment variable `SELECTORS_BENCHMARK` is set, which the script does.
Pass an element count to change the tree size: `script/benchmark 100000`.

It builds a page-shaped `DOMTree` (`BenchmarkPage`: sections, articles, paragraphs, lists, and links, with classes, IDs, and attributes from a fixed pseudo-random sequence) and matches the selectors of `Tests/Fixtures/Benchmark/selectors.json` against every element through `DOMSelectorTree`, twice: trying every selector, and trying only the selectors whose `bucketKey` the element can satisfy.
Both must find the same matches.
Re-run it before changing anything on the matching path.

Apple M1, Swift 6.4.2, release build, 20,010 elements, 350 selectors, best of 5 runs:

| Way                 | Time (ms) | Pairs tried | ns per pair |
|---------------------|----------:|------------:|------------:|
| every selector      |     345.9 |   7,003,500 |        49.4 |
| bucketed by the key |      70.0 |     488,153 |       143.4 |

Bucketing tries 7% of the pairs and takes a fifth of the time.
A pair that survives the bucket costs more because it is more likely to need the walk up the tree that a fast reject would have skipped.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
