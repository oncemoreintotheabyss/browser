# JSRegExp

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

JSRegExp implements ECMAScript regular expressions ([ECMA-262 22.2](https://tc39.es/ecma262/#sec-regexp-regular-expression-objects)) on plain UTF-16 code units, with no dependency on the JavaScript engine: the flags, the Pattern grammar in every mode (no flags, `u`, `v`) with Annex B's web-compatibility grammar for patterns without `u` or `v` ([B.1.2](https://tc39.es/ecma262/#sec-regular-expressions-patterns)), and every early error of 22.2.1.1 and B.1.2.1; and the matcher (22.2.2): backtracking over code units, or code points with `u` or `v`, with captures, named groups, lookarounds, backreferences, case-insensitive matching, Unicode properties, class sets with strings, and the start-position rules of `g` and `y`.

Not here: the `RegExp` constructor and prototype methods, `lastIndex` on objects, `String.prototype.replace` and the other built-ins that call into a regular expression, and a compiled or JIT matcher.

## Contract

Everything public is a `Sendable` value type: the pattern in `Sources/JSRegExp/Pattern/`, the matcher's three types at the top of `Sources/JSRegExp/`.
JSParser (J2) consumes it to report pattern errors in regular expression literals; the `RegExp` built-ins will consume it later.
JSRegExp consumes nothing from other packages.
It uses the system's ICU for character properties.

- `JSRegExpFlags(source:)` reads flags written as source text (`"gimsuy"`) from UTF-16 code units, and throws for an unknown flag, a repeated flag, or `u` with `v`.
- `JSRegExpPattern(source:flags:)` parses a pattern given as UTF-16 code units, as `RegExpInitialize` does, and throws a `JSRegExpSyntaxError` (a message and an offset) for any early error.
  With `u` or `v` the code units are decoded to code points first (a lone surrogate stays a code point); without, each code unit is a character.
- A `JSRegExpPattern` is the tree (`root`), the flags, `captureCount`, and `groupNames` (by group number; element 0 is the whole match).
  `groupIndices(named:)` lists the groups that share a name.
- `JSRegExpNode` is an indirect enum, one case per construct: `disjunction`, `alternative`, `assertion`, `lookaround`, `quantified`, `character`, `dot`, `characterClass`, `classEscape`, `capturingGroup`, `group` (non-capturing, with modifiers), and `backreference`.
  Escapes are resolved: a `character` holds a character value (a code unit without `u` or `v`, a code point with either).
- A `JSRegExpCharacterClass` is a negation flag, an operation (`union`, or with `v` `intersection` or `subtraction`), and operands: characters, ranges, class escapes, nested classes, and `\q{...}` strings.
- `\p{...}` resolves to a `JSRegExpProperty` with canonical names, so every alias of a property is the same value.
- `JSRegExpMatcher(pattern:)` compiles a pattern once.
  `match(_:at:stepLimit:)` is the pattern's matcher closure (CompilePattern): does it match starting exactly at a code unit index.
  `exec(_:lastIndex:stepLimit:)` is the search of RegExpBuiltinExec: from `lastIndex` with `g` or `y` (only there with `y`), from 0 otherwise, advancing by code points with `u` or `v`.
  Input is `[UInt16]`, lone surrogates allowed.
- A `JSRegExpMatch` is `captures: [Range<Int>?]` in code unit indices: element 0 the whole match, then one per group, nil for a group that did not participate.
  These are the match indices `d` reports.
  `range(ofGroupNamed:in:)` picks the participating group among those that share a name.
- `JSRegExpStepLimitExceeded` is thrown when a match runs more instructions than the `stepLimit` the embedder passed (nil means no limit).
  `JSRegExpMatcher.defaultStepLimit` is JavaScriptCore's limit, for patterns from pages.

### What the `RegExp` built-ins will need

- `RegExpInitialize`: `JSRegExpFlags(source:)` and `JSRegExpPattern(source:flags:)` on the strings, then a `JSRegExpMatcher` kept in `[[RegExpMatcher]]`; a `JSRegExpSyntaxError` becomes a `SyntaxError`.
  `source` needs EscapeRegExpPattern, which is not here.
- `RegExpBuiltinExec`: ToLength of `lastIndex`, then `exec`; on no match with `g` or `y`, set `lastIndex` to 0; on a match with `g` or `y`, set it to `match.range.upperBound`.
  Build the array from `captures` (substrings of the input), `index` from `match.range.lowerBound`, `groups` from `pattern.groupNames` (a duplicated name takes the participating group), and with `d` the `indices` array from the same ranges (MakeMatchIndicesIndexPairArray).
- A policy for `JSRegExpStepLimitExceeded`: nothing in the specification says.
  Following Safari, pass `JSRegExpMatcher.defaultStepLimit` and treat the error as no match (see the step limit decision).
- `Symbol.replace`, `split`, `matchAll` and the rest are built on `exec` with `lastIndex`; AdvanceStringIndex for empty matches is the built-in's job, as in the specification.
- The JSParser tree keeps a literal's text, so evaluating a literal parses its pattern again; caching the compiled matcher per literal site is the interpreter's choice.

## Conformance

The pattern syntax tests are test262's `test/language/literals/regexp` and `test/annexB/language/literals/regexp`, run by JSParser through its seam: every negative syntax test there passes.

JSRegExp's own conformance runs in `script/test` (a release build with testing enabled: the property escape tests match every code point several times, minutes in debug, seconds in release). test262 is fetched by `script/bootstrap` at the commit JSParser and JSLexer pin, with `test/built-ins/RegExp` and `test/annexB/built-ins/RegExp`.

- **Generated tests, run in place**: `built-ins/RegExp/property-escapes/generated`, its `strings` folder, and `built-ins/RegExp/unicodeSets/generated` are read from `Suites/test262` by `GeneratedTest262Tests`, which reimplements the harness's `buildString`, `testPropertyEscapes`, and `testPropertyOfStrings` over the matcher, and expects each negative test's literal to fail to parse.
  How many pass is on [its row on the conformance site](https://oncemoreintotheabyss.github.io/browser/spec/javascript/test262-generated-regexp/).
- **Ported tests**: `script/port-test262` (Ruby) extracts from every other file in those folders the checks that need no interpreter: a regular expression literal's `exec` or `test` on a string literal, with what the test asserts (match or not, captures, index), and the patterns that must be a `SyntaxError` (negative parse tests, and `new RegExp` with string literals inside `assert.throws(SyntaxError, ...)`).
  They go to `Tests/Fixtures/test262/matches.json` (296 cases) and `syntax-errors.json` (408), as JavaScript source text, and `PortedTest262Tests` runs them.
  `--skipped` lists what the script saw and did not understand (about a hundred calls, mostly through a variable).
- **Ratchet**: ConformanceRunner's.
  Failures are listed per upstream directory or fixture in `Tests/ExpectedFailures/test262/` (`test/<directory>.txt`, `matches.txt`, `syntax-errors.txt`), one test (or `file #n` case) per line; an unlisted failure and a listed pass both fail the run.
  The lists are empty today, so there are no files.
  `CONFORMANCE_RATCHET=record script/test` writes them; ConformanceRunner's `AGENT.md` has the other switches.
- **Report**: `GeneratedTest262Tests` reports `property-escapes/generated` and its `strings` folder as `test262 generated RegExp`.
  It checks `unicodeSets/generated` without reporting it: JSInterpreter runs those files end to end through the real harness and its `test262 built-ins` row counts them (`ConformanceRows.generatedReportedByJSInterpreter`).
  The ported tests are not reported: they are extracts of upstream files, not the files themselves.
- Everything else in `built-ins/RegExp` exercises the `RegExp` object, its prototype, `lastIndex`, and the symbol methods, and waits for the interpreter.

Unit tests check the tree, the early errors, and the examples of the specification's notes in 22.2.2.

## Unicode data

Character properties come from the system's ICU (`import ICU`, the SDK's `unicode/uchar.h`), whose Unicode version is the SDK's (`U_UNICODE_VERSION`, 17.0 in the macOS 27 SDK).
What ICU does not expose is generated from the Unicode Character Database by `script/generate-unicode-data` into `Sources/JSRegExp/Resources/`, which is committed:

- `property-value-aliases.txt`: the spellings of General_Category and Script values (`PropertyValueAliases.txt`).
- `script-extensions.txt`: Script_Extensions (`ScriptExtensions.txt`).
- `emoji-sequences.txt`: the binary properties of strings (`emoji-sequences.txt`, `emoji-zwj-sequences.txt`).

The Unicode version in the script should match the SDK's ICU and test262's generated property escape tests (both 17.0.0 today).

From ICU: General_Category (`u_getIntPropertyMap`), Script (the same), every binary property of Table 66 but `Any`, `ASCII`, and `Assigned` (`u_hasBinaryProperty` over every code point, built once per property and cached), simple case folding (`u_foldCase`), uppercasing for Canonicalize without `u` or `v` (`u_strToUpper`), and ID_Start and ID_Continue for group names.
From the generated tables: the spellings of property values, Script_Extensions (ICU's `uscript.h` is not in the SDK), and the properties of strings (ICU can test a string, `u_stringHasBinaryProperty`, but not list them).

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
