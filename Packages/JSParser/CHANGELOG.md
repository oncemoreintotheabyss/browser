# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- The test262 ratchets write their counts for the repo's conformance report.
- Added the early errors for regular expression patterns, through JSRegExp, which now also checks the flags. Every negative syntax test under test262's `test/language` and `test/annexB/language` is rejected.
- Added scope analysis: `JSScopeAnalysis` gives every scope, the bindings each declares, what each reference resolves to, which bindings are captured, Annex B function hoisting, and what each function uses (`this`, `arguments`, `super`, `new.target`, direct `eval`).
- Added the early errors for regular expression flags: an unknown flag, a repeated flag, or `u` with `v`.
- Fixed early errors test262 found: a call is an assignment target in sloppy mode (it fails when run), `arguments` may be a label in a class field or static block, `await` may be bound in a function inside a static block, a `var` in `for-of` may redeclare a `catch` parameter, `using` is rejected directly in a `switch` case, and `for (using of = ...;;)` is a declaration.

- Added test262 conformance: negative syntax tests must be rejected and all other tests must parse, in sloppy mode, strict mode, or as a Module as each test's front matter says, with expected-failures lists that can only shrink.
- Added fixture tests: source files in `Tests/Fixtures/` with expected syntax tree dumps.
- Added a guard against stack overflow on deeply nested source.
- Added early errors: redeclarations, invalid assignment targets, reserved words, strict mode restrictions, labels, `break` and `continue` targets, `super` and `new.target` placement, duplicate `__proto__`, private names, and module export checks.
- Added modules: import and export declarations, import attributes, `import()`, and `import.meta`.
- Added classes: methods, accessors, fields, private names, and static blocks.
- Added functions of every kind: declarations, expressions, arrow functions, generators, async functions, and methods.
- Added statements and declarations, with automatic semicolon insertion and directive prologues.
- Added expressions, with destructuring patterns reinterpreted from the cover grammars.
- Added the syntax tree: `JSSyntaxTree`, `JSNode`, `JSNodeKind`, and a deterministic text dump.
- Generated the JSParser package.
