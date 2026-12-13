# JSRegExp

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

JSRegExp implements ECMAScript regular expressions ([ECMA-262 22.2](https://tc39.es/ecma262/#sec-regexp-regular-expression-objects)) on plain UTF-16 code units, with no dependency on the JavaScript engine: the flags, the Pattern grammar in every mode (no flags, `u`, `v`) with Annex B's web-compatibility grammar for patterns without `u` or `v` ([B.1.2](https://tc39.es/ecma262/#sec-regular-expressions-patterns)), and every early error of 22.2.1.1 and B.1.2.1; and the matcher (22.2.2): backtracking over code units, or code points with `u` or `v`, with captures, named groups, lookarounds, backreferences, case-insensitive matching, Unicode properties, class sets with strings, and the start-position rules of `g` and `y`.

Not here: the `RegExp` constructor and prototype methods, `lastIndex` on objects, `String.prototype.replace` and the other built-ins that call into a regular expression, and a compiled or JIT matcher.

## Contract

Everything public is a `Sendable` value type: the pattern in `Sources/JSRegExp/Pattern/`, the matcher's three types at the top of `Sources/JSRegExp/`.
JSParser (J2) consumes it to report pattern errors in regular expression literals; the `RegExp` built-ins will consume it later. JSRegExp consumes nothing from other packages. It uses the system's ICU for character properties.

- `JSRegExpFlags(source:)` reads flags written as source text (`"gimsuy"`) from UTF-16 code units, and throws for an unknown flag, a repeated flag, or `u` with `v`.
- `JSRegExpPattern(source:flags:)` parses a pattern given as UTF-16 code units, as `RegExpInitialize` does, and throws a `JSRegExpSyntaxError` (a message and an offset) for any early error. With `u` or `v` the code units are decoded to code points first (a lone surrogate stays a code point); without, each code unit is a character.
- A `JSRegExpPattern` is the tree (`root`), the flags, `captureCount`, and `groupNames` (by group number; element 0 is the whole match). `groupIndices(named:)` lists the groups that share a name.
- `JSRegExpNode` is an indirect enum, one case per construct: `disjunction`, `alternative`, `assertion`, `lookaround`, `quantified`, `character`, `dot`, `characterClass`, `classEscape`, `capturingGroup`, `group` (non-capturing, with modifiers), and `backreference`. Escapes are resolved: a `character` holds a character value (a code unit without `u` or `v`, a code point with either).
- A `JSRegExpCharacterClass` is a negation flag, an operation (`union`, or with `v` `intersection` or `subtraction`), and operands: characters, ranges, class escapes, nested classes, and `\q{...}` strings.
- `\p{...}` resolves to a `JSRegExpProperty` with canonical names, so every alias of a property is the same value.
- `JSRegExpMatcher(pattern:)` compiles a pattern once. `match(_:at:stepLimit:)` is the pattern's matcher closure (CompilePattern): does it match starting exactly at a code unit index. `exec(_:lastIndex:stepLimit:)` is the search of RegExpBuiltinExec: from `lastIndex` with `g` or `y` (only there with `y`), from 0 otherwise, advancing by code points with `u` or `v`. Input is `[UInt16]`, lone surrogates allowed.
- A `JSRegExpMatch` is `captures: [Range<Int>?]` in code unit indices: element 0 the whole match, then one per group, nil for a group that did not participate. These are the match indices `d` reports. `range(ofGroupNamed:in:)` picks the participating group among those that share a name.
- `JSRegExpStepLimitExceeded` is thrown when a match runs more instructions than the `stepLimit` the embedder passed (nil means no limit).

### What the `RegExp` built-ins will need

- `RegExpInitialize`: `JSRegExpFlags(source:)` and `JSRegExpPattern(source:flags:)` on the strings, then a `JSRegExpMatcher` kept in `[[RegExpMatcher]]`; a `JSRegExpSyntaxError` becomes a `SyntaxError`. `source` needs EscapeRegExpPattern, which is not here.
- `RegExpBuiltinExec`: ToLength of `lastIndex`, then `exec`; on no match with `g` or `y`, set `lastIndex` to 0; on a match with `g` or `y`, set it to `match.range.upperBound`. Build the array from `captures` (substrings of the input), `index` from `match.range.lowerBound`, `groups` from `pattern.groupNames` (a duplicated name takes the participating group), and with `d` the `indices` array from the same ranges (MakeMatchIndicesIndexPairArray).
- A policy for `JSRegExpStepLimitExceeded`: which limit, and what a script sees. Engines differ; nothing in the specification says.
- `Symbol.replace`, `split`, `matchAll` and the rest are built on `exec` with `lastIndex`; AdvanceStringIndex for empty matches is the built-in's job, as in the specification.
- The JSParser tree keeps a literal's text, so evaluating a literal parses its pattern again; caching the compiled matcher per literal site is the interpreter's choice.

## Conformance

The pattern syntax tests are test262's `test/language/literals/regexp` and `test/annexB/language/literals/regexp`, run by JSParser through its seam: every negative syntax test there passes.

JSRegExp's own conformance runs in `script/test` (a release build with testing enabled: the property escape tests match every code point several times, minutes in debug, seconds in release). test262 is fetched by `script/bootstrap` at the commit JSParser and JSLexer pin, with `test/built-ins/RegExp` and `test/annexB/built-ins/RegExp`.

- **Generated tests, run in place**: `built-ins/RegExp/property-escapes/generated`, its `strings` folder, and `built-ins/RegExp/unicodeSets/generated` are read from `Suites/test262` by `GeneratedTest262Tests`, which reimplements the harness's `buildString`, `testPropertyEscapes`, and `testPropertyOfStrings` over the matcher, and expects each negative test's literal to fail to parse. How many pass is on [its row on the conformance site](https://oncemoreintotheabyss.github.io/browser/spec/javascript/test262-generated-regexp/).
- **Ported tests**: `script/port-test262` (Ruby) extracts from every other file in those folders the checks that need no interpreter: a regular expression literal's `exec` or `test` on a string literal, with what the test asserts (match or not, captures, index), and the patterns that must be a `SyntaxError` (negative parse tests, and `new RegExp` with string literals inside `assert.throws(SyntaxError, ...)`). They go to `Tests/Fixtures/test262/matches.json` (296 cases) and `syntax-errors.json` (408), as JavaScript source text, and `PortedTest262Tests` runs them. `--skipped` lists what the script saw and did not understand (about a hundred calls, mostly through a variable).
- **Ratchet**: failures are listed per upstream directory or fixture in `Tests/ExpectedFailures/`, one test (or `file #n` case) per line; an unlisted failure and a listed pass both fail the run. The lists are empty today, so there are no files. `JSREGEXP_RECORD_EXPECTED_FAILURES=1 script/test` rewrites them.
- **Report**: `GeneratedTest262Tests` writes each directory's counts to `.build/conformance/` as `test262 generated RegExp`, with `Support/ConformanceResult.swift` (a copy of the repo's template), for the repo's conformance report. The ported tests are not reported: they are extracts of upstream files, not the files themselves.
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

Newest first. What was chosen, what was rejected, and why.

- **The generated RegExp row's upstream total is its files, one test each.** A pattern means the same in strict and sloppy code, and the row runs every file in its three directories, so upstream equals ran. The rest of `built-ins/RegExp` is not added as unrun files: JSInterpreter's `test262 built-ins` row already counts it, and counting it twice would inflate the JavaScript area.

- **test262's generated tests are read in place; the rest is ported to fixtures.** The generated files are machine-written in three shapes and 2.9 MB, so reading them from `Suites/` at test time (as JSParser does) keeps the repo small and follows upstream exactly. The hand-written tests come in many shapes, so a Ruby script extracts the ones it understands into reviewed fixtures (as JSNumerics does). Rejected: fixtures for the generated tests (megabytes of copies); running the hand-written tests in place (it means guessing their shape on every run).
- **The tests run in a release build.** `script/test` is `swift test -c release -Xswiftc -enable-testing`: the property escape tests take about 90 seconds of wall time in debug and 4 in release. Rejected: sampling the property escape tests (they are the only check on the ICU data).
- **Private use characters are corrected after reading ICU.** Apple's ICU gives some characters in U+F700 to U+F8FF (Apple's corporate use, such as the Apple logo) a General_Category, Script, and binary properties of their own; the Unicode Character Database, and test262, say every private use character is `gc=Co`, `sc=Zzzz`, with no binary property but `Any` and `Assigned`. `ICUProperties` applies that to the three private use ranges.
- **Every `\p{...}` set is case folded under `v` and `i`, including `\p{Lu}`.** The specification's CompileToCharSet applies MaybeSimpleCaseFolding to `\p{name=value}` and to a lone binary property, but its branch for a lone General_Category value returns without it. That looks like an oversight (the two spellings of one category would differ inside a complement or a set operation), no test262 test tells them apart, and the tree does not record the spelling. Revisit if the specification or test262 says otherwise.
- **The matcher is a backtracking interpreter with an explicit stack, not continuation closures.** The specification's matchers are closures that call their continuation, which in Swift recurses once or more per character matched: a 100,000-character input overflows a thread's stack. The tree is compiled to a list of instructions (character test, split, jump, group open and close, four loop steps that are RepeatMatcher, lookaround, backreference, assertion) and run with a program counter, a stack of choice points, and a trail of slot writes to undo on backtracking. Recursion is only into lookaround bodies, as deep as the pattern nests them. Rejected: closures (stack depth grows with input); a Pike VM or DFA (cannot do backreferences or the specification's priority order).
- **A greedy quantifier over a single-character atom is one instruction.** `a*`, `.+`, `[^x]{2,}` and the like read as far as they can and leave one choice point that gives back a character at a time. Such an atom always reads one character and has no groups, so the empty check and capture resets of RepeatMatcher have nothing to do; the result is the same, without a choice point per character.
- **Case-insensitive sets are canonicalized once, when compiled.** CharacterSetMatcher asks whether some character of the set canonicalizes to Canonicalize(ch); the compiler maps the set through Canonicalize (only the about 1,400 characters Canonicalize changes need work) so a match is one Canonicalize and one binary search. The tables of changed characters are built once from ICU: simple case folding over all code points for `u` and `v`, and the toUppercase rule over all code units without.
- **The step limit counts instructions and is set per call by the embedder.** `stepLimit: nil` means none. A step is one instruction, one character of a greedy run, or one backtrack; the limit covers a whole `exec` search. Reaching it throws `JSRegExpStepLimitExceeded` and the embedder decides what a script sees. Rejected: a fixed limit in the package (the right number depends on the host), and a time limit (not reproducible).
- **Positions are code unit indices in every mode.** With `u` or `v` the matcher decodes a surrogate pair where it reads, which gives the same matches as the specification's list of code points as long as every position is a character boundary; `exec` and `match` move a start between the halves of a pair back to the pair, as RegExpBuiltinExec's "the character that was obtained from element lastIndex" says. The built-ins then need no GetStringIndex.

- **RegExp modifiers are implemented.** `(?ims-ims: ...)` is in the current specification text (RegularExpressionModifiers, 22.2.1, and UpdateModifiers, 22.2.2.7.4), and test262 tests it. A modifiers group is a `group` node with its `JSRegExpModifiers`; `(?:` is the same production with none.
- **Duplicate group names are allowed in different alternatives.** The current text's early error uses MightBothParticipate (22.2.1.4). The parser records each named group's place as the list of (disjunction, alternative) pairs that contain it; two groups may share a name if the first place where their lists differ is the same disjunction. `\k<name>` is `.named(name)`, and `groupIndices(named:)` gives every group it may refer to.
- **The pattern is scanned once before it is parsed.** Without `u` or `v`, whether `\5` is a backreference depends on how many groups the whole pattern has (B.1.2 AtomEscape), and whether `\k` is one depends on whether any group has a name (B.1.2.9 ParsePattern parses twice). `CaptureScan` counts groups and finds names in one pass that skips escapes and classes, so the parser runs once with every grammar parameter known. Rejected: parsing twice as ParsePattern describes (same result, twice the work, and the first parse's DecimalEscapes would still need the count).
- **The tree is an indirect enum, not a flat array.** A pattern is small and built once; the matcher walks it once to compile. Rejected: JSParser's flat node array, which pays off for millions of nodes, not dozens.
- **Escapes are resolved in the tree, and Annex B's fallbacks happen in the parser.** `\x41` is `.character(0x41)`; `[\d-z]` without `u` is the three operands of CharacterRangeOrUnion (B.1.2.8.1); `\c` with no control letter is a `\` character. A consumer never needs to know how a character was written.
- **Quantifier bounds saturate at `Int.max`.** DecimalDigits has no limit, but no input is longer than `Int.max`, so a saturated bound matches the same strings. The `{n,m}` order check compares the digits exactly, so it is not fooled by saturation.
- **Property names are checked against the Unicode data, not ICU's lookup.** The specification requires exact spellings (UnicodeMatchPropertyValue: case, `_`, and `-` all count; no `Is` prefix) and forbids names it does not list. ICU's `u_getPropertyValueEnum` matches loosely and knows ISO 15924 scripts Unicode does not encode. Binary property names are Table 66 and 67 of the specification, written out in `BinaryPropertyNames.swift`; General_Category and Script values come from `PropertyValueAliases.txt`.
- **Generated Unicode data is in resource files, not Swift source.** The tables (about 3,500 lines) would break the 400-line file limit as Swift literals, or need many split files. They are plain text read once through `Bundle.module`. Rejected: one Swift file per few hundred entries (noise in every diff); compressing them into string literals (unreadable).
- **ID_Start and ID_Continue for group names come from ICU.** `u_hasBinaryProperty` with `UCHAR_ID_START` and `UCHAR_ID_CONTINUE`, which is the SDK's Unicode version.
