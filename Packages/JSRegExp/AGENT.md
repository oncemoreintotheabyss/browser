# JSRegExp

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

JSRegExp implements ECMAScript regular expressions ([ECMA-262 22.2](https://tc39.es/ecma262/#sec-regexp-regular-expression-objects)) on plain UTF-16 code units, with no dependency on the JavaScript engine: the flags, the Pattern grammar in every mode (no flags, `u`, `v`) with Annex B's web-compatibility grammar for patterns without `u` or `v` ([B.1.2](https://tc39.es/ecma262/#sec-regular-expressions-patterns)), and every early error of 22.2.1.1 and B.1.2.1.

Not here: the `RegExp` constructor and prototype methods, `lastIndex` on objects, `String.prototype.replace` and the other built-ins that call into a regular expression, and a compiled or JIT matcher.

## Contract

Everything public is a `Sendable` value type in `Sources/JSRegExp/Pattern/`.
JSParser (J2) consumes it to report pattern errors in regular expression literals; the `RegExp` built-ins will consume it later. JSRegExp consumes nothing from other packages. It uses the system's ICU for character properties.

- `JSRegExpFlags(source:)` reads flags written as source text (`"gimsuy"`) from UTF-16 code units, and throws for an unknown flag, a repeated flag, or `u` with `v`.
- `JSRegExpPattern(source:flags:)` parses a pattern given as UTF-16 code units, as `RegExpInitialize` does, and throws a `JSRegExpSyntaxError` (a message and an offset) for any early error. With `u` or `v` the code units are decoded to code points first (a lone surrogate stays a code point); without, each code unit is a character.
- A `JSRegExpPattern` is the tree (`root`), the flags, `captureCount`, and `groupNames` (by group number; element 0 is the whole match). `groupIndices(named:)` lists the groups that share a name.
- `JSRegExpNode` is an indirect enum, one case per construct: `disjunction`, `alternative`, `assertion`, `lookaround`, `quantified`, `character`, `dot`, `characterClass`, `classEscape`, `capturingGroup`, `group` (non-capturing, with modifiers), and `backreference`. Escapes are resolved: a `character` holds a character value (a code unit without `u` or `v`, a code point with either).
- A `JSRegExpCharacterClass` is a negation flag, an operation (`union`, or with `v` `intersection` or `subtraction`), and operands: characters, ranges, class escapes, nested classes, and `\q{...}` strings.
- `\p{...}` resolves to a `JSRegExpProperty` with canonical names, so every alias of a property is the same value.

## Conformance

The pattern syntax tests are test262's `test/language/literals/regexp` and `test/annexB/language/literals/regexp`, run by JSParser through its seam: every negative syntax test there passes.
JSRegExp's own tests check the tree and the early errors directly.

`script/bootstrap` fetches test262 at the commit JSParser and JSLexer pin, with `test/built-ins/RegExp` and `test/annexB/built-ins/RegExp`, for the matcher's conformance tests.

## Unicode data

Character properties come from the system's ICU (`import ICU`, the SDK's `unicode/uchar.h`), whose Unicode version is the SDK's (`U_UNICODE_VERSION`, 17.0 in the macOS 27 SDK).
What ICU does not expose is generated from the Unicode Character Database by `script/generate-unicode-data` into `Sources/JSRegExp/Resources/`, which is committed:

- `property-value-aliases.txt`: the spellings of General_Category and Script values (`PropertyValueAliases.txt`).
- `script-extensions.txt`: Script_Extensions (`ScriptExtensions.txt`).
- `emoji-sequences.txt`: the binary properties of strings (`emoji-sequences.txt`, `emoji-zwj-sequences.txt`).

The Unicode version in the script should match the SDK's ICU and test262's generated property escape tests (both 17.0.0 today).

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **RegExp modifiers are implemented.** `(?ims-ims: ...)` is in the current specification text (RegularExpressionModifiers, 22.2.1, and UpdateModifiers, 22.2.2.7.4), and test262 tests it. A modifiers group is a `group` node with its `JSRegExpModifiers`; `(?:` is the same production with none.
- **Duplicate group names are allowed in different alternatives.** The current text's early error uses MightBothParticipate (22.2.1.4). The parser records each named group's place as the list of (disjunction, alternative) pairs that contain it; two groups may share a name if the first place where their lists differ is the same disjunction. `\k<name>` is `.named(name)`, and `groupIndices(named:)` gives every group it may refer to.
- **The pattern is scanned once before it is parsed.** Without `u` or `v`, whether `\5` is a backreference depends on how many groups the whole pattern has (B.1.2 AtomEscape), and whether `\k` is one depends on whether any group has a name (B.1.2.9 ParsePattern parses twice). `CaptureScan` counts groups and finds names in one pass that skips escapes and classes, so the parser runs once with every grammar parameter known. Rejected: parsing twice as ParsePattern describes (same result, twice the work, and the first parse's DecimalEscapes would still need the count).
- **The tree is an indirect enum, not a flat array.** A pattern is small and built once; the matcher walks it once to compile. Rejected: JSParser's flat node array, which pays off for millions of nodes, not dozens.
- **Escapes are resolved in the tree, and Annex B's fallbacks happen in the parser.** `\x41` is `.character(0x41)`; `[\d-z]` without `u` is the three operands of CharacterRangeOrUnion (B.1.2.8.1); `\c` with no control letter is a `\` character. A consumer never needs to know how a character was written.
- **Quantifier bounds saturate at `Int.max`.** DecimalDigits has no limit, but no input is longer than `Int.max`, so a saturated bound matches the same strings. The `{n,m}` order check compares the digits exactly, so it is not fooled by saturation.
- **Property names are checked against the Unicode data, not ICU's lookup.** The specification requires exact spellings (UnicodeMatchPropertyValue: case, `_`, and `-` all count; no `Is` prefix) and forbids names it does not list. ICU's `u_getPropertyValueEnum` matches loosely and knows ISO 15924 scripts Unicode does not encode. Binary property names are Table 66 and 67 of the specification, written out in `BinaryPropertyNames.swift`; General_Category and Script values come from `PropertyValueAliases.txt`.
- **Generated Unicode data is in resource files, not Swift source.** The tables (about 3,500 lines) would break the 400-line file limit as Swift literals, or need many split files. They are plain text read once through `Bundle.module`. Rejected: one Swift file per few hundred entries (noise in every diff); compressing them into string literals (unreadable).
- **ID_Start and ID_Continue for group names come from ICU.** `u_hasBinaryProperty` with `UCHAR_ID_START` and `UCHAR_ID_CONTINUE`, which is the SDK's Unicode version.
