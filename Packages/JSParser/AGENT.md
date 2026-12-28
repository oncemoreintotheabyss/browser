# JSParser

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

JSParser implements the syntactic grammar of ECMAScript ([ECMA-262, "ECMAScript Language: Scripts and Modules"](https://tc39.es/ecma262/#sec-ecmascript-language-scripts-and-modules) and the sections on expressions, statements, functions, and classes it builds on) plus the syntactic parts of Annex B.
It turns the source text of a Script or a Module into a syntax tree, and reports the early errors: the static semantics rules that make a text a `SyntaxError` before any of it runs.

It does not evaluate anything.
Regular expression literals are checked by JSRegExp (J7), which `Parser/JSParser+RegularExpressions.swift` calls: their flags and their pattern are early errors, but the tree keeps the literal's text, not JSRegExp's pattern tree.
It does not implement proposals that are not in ECMA-262 (the `import source` declaration), with three exceptions: `import.source(specifier)`, an `importExpression` whose `phase` is `source`; deferred import evaluation, `import defer * as ns from "module"` and `import.defer(specifier, options)`, whose `importDeclaration` and `importExpression` have the phase `defer`; and decorators, before a class (declared, exported, or an expression) and before a class element other than a static block or the constructor.
A class's or element's decorators are kept beside the nodes, in `JSSyntaxTree.decorators(of:)`, not in the node.
An auto-accessor (`accessor x = 1;`, the proposal's FieldDefinition) is a `propertyDefinition` with the `isAutoAccessor` flag; `accessor` written with an escape, or followed by a line break, `;`, `=`, or `(`, is an element named `accessor`.
It resolves names for the compiler (`JSScopeAnalysis`): see "Scope analysis".

## Contract

Everything public is in `Sources/JSParser/` and is a `Sendable` value type.
JSBytecode (J3) is the consumer.
JSParser consumes JSLexer (J1), JSRegExp (J7) for the early errors of regular expression literals, and Infra for the scalar value string check (ECMA-262's IsStringWellFormedUnicode).

- `JSParser(source:sourceType:).parse()` returns a `JSSyntaxTree` or throws a `JSSyntaxError` for the first error.
  `JSParser(codeUnits:sourceType:)` parses source given as UTF-16 code units, which may hold lone surrogates (the source of `eval`); its offsets count the bytes of its generalized UTF-8, three for a lone surrogate as for U+FFFD in UTF-8.
  With `evalOptions` (`JSEvalOptions`) the source is direct eval code: strict if its caller is, and with `new.target`, `super.x`, and `super()` allowed and `arguments` forbidden as the caller's function allows.
  Its `privateNames` are the private names of the classes around the eval, which its code may use; the analysis resolves such a use to no binding, so the compiler resolves it against the caller.
- `JSSyntaxTree` is flat.
  `nodes` holds every `JSNode`; a node names its children by `JSNodeID` (an index into `nodes`) or `JSNodeList` (a slice of `listItems`).
  `root` is the `program`.
  Children come before their parents in `nodes`.
- `JSNode` is a `JSNodeKind` and a `JSSourceRange` (UTF-8 offsets, end exclusive).
- `JSNodeKind` is an enum with one case per node type.
  Its payloads are only identifiers, lists, small enums, flags, and numbers: no references.
- Identifier names are interned: `identifier(name:)` and `privateName(name:)` carry a `JSNameID` into `names`, and equal names have equal identifiers.
  `names` also holds BigInt digits and regular expression flags, which are not interned.
- String and template values and regular expression patterns are `JSStringID`s into `strings`, as UTF-16 code units (they may hold lone surrogates).
- Functions of every kind share `JSFunction` (name, parameters, body, `JSFunctionFlags`); classes share `JSClass`.
- `JSSyntaxTree.decorators(of:)` is the list of decorator expressions (an `identifier`, a `memberExpression`, a `callExpression`, or a `parenthesizedExpression`) of a class or class element node, empty for most.
  A class's decorators are resolved in the scope around it, an element's in the class's scope.
- `JSSyntaxTree.dump()` is a deterministic text form, for tests and for reading.
- `JSSyntaxError` is a message, a UTF-8 offset, and `isResourceLimit` (true when the source is nested too deeply for the stack).
- `JSScopeAnalysis(tree:)` gives the scopes, bindings, and resolved references of a tree: see "Scope analysis".

### The shape of the tree

The node kinds follow [ESTree](https://github.com/estree/estree), so the tree can be checked against other tools.
The differences:

- **Parentheses are kept**: `parenthesizedExpression`.
  The specification asks whether a target is parenthesized (`(a) = function () {}` does not name the function), and early errors need it.
- **`chainExpression`** wraps a whole optional chain, as in ESTree; `isOptional` marks the links written `?.`.
- **`elision`** is a node, so a list never has holes.
- **Literals are separate kinds** (`numberLiteral`, `stringLiteral`, `bigIntLiteral`, `booleanLiteral`, `nullLiteral`, `regularExpressionLiteral`) instead of one `Literal`.
- **A directive** is an `expressionStatement` with `isDirective`.
- **`export` of a declaration** is `exportDeclaration`; `exportNamedDeclaration` is only the `export { ... }` form.
- **A shorthand property** (`{ a }`) has two `identifier` nodes with the same range, one as key and one as value.
- **A class method** (`methodDefinition`) spans its MethodDefinition, without decorators or `static`, so its range is the source text Function.prototype.toString gives; ESTree's starts at the class element.
- **`using`** and **`await using`** are `variableDeclaration` kinds.
- **`superExpression`** and **`thisExpression`** are named as expressions; `metaProperty` carries which of the two it is.
- **Patterns**: a pattern that was parsed as an expression (the left of `=`, arrow parameters, the head of `for-in` and `for-of`) is rewritten in place to `arrayPattern`, `objectPattern`, `assignmentPattern`, and `restElement`.
  In an assignment pattern a target may still be a `memberExpression` or a `parenthesizedExpression` around a simple target.

### Scope analysis

`JSScopeAnalysis(tree:)` is a separate pass over a finished tree, in `Sources/JSParser/Scopes/`.
It is a side table keyed by `JSNodeID`, plain data like the tree:

- `scopes`: one `JSScope` per environment the specification creates, with its `JSScopeKind`, the node that opens it, its parent, its `functionScope` (the nearest function boundary), its bindings, and `JSScopeFlags`.
  `scopes(openedBy:)` finds them from the tree; a named function expression opens two (`functionName`, then `function`).
- `bindings`: one `JSBinding` per name per scope, with its `JSBindingKind`, declaring node, `JSBindingFlags` (`read`, `written`, `captured`), and for a sloppy mode block-level function the `var` that Annex B.3.2 also assigns (`annexBVariable`).
  `binding(declaredBy:)` finds one from its identifier.
- `references`: one `JSReference` per identifier evaluated as a reference (and per `privateName` in `a.#b` or `#b in a`), with its access (`read`, `write`, `readWrite`), the binding it resolves to or nil for a global, and `isDynamic` when a `with` or a sloppy direct `eval` may intercept it.
  `reference(at:)` finds one from its node.
- Function boundaries carry what changes how a function is compiled: `usesThis`, `usesSuperProperty`, `usesSuperCall`, `usesNewTarget`, `directEval`, `needsArgumentsObject`, and `parameterExpressions` (the body then has a `functionBody` scope of its own).
  Arrow functions pass the first five on to the function they take `this` from.
- `dump(tree:)` is a deterministic text form.
  Fixtures are in `Tests/Fixtures/Scopes/`, with the listing in `.scopes` files; every tree test262 parses is also analyzed, so the analysis cannot trap on anything the parser accepts.

### What the compiler will still need

- Line and column for a node: `JSSourceRange` has only offsets.
  A line table built from the source is enough.
- Which references to a lexical binding may run before its declaration (temporal dead zone checks).
  The analysis does not try to prove a check unnecessary.
- The name `*default*` for `export default function () {}` and `export default` expressions: the analysis makes no binding for an anonymous default export.

## Conformance

The suite is [test262](https://github.com/tc39/test262), fetched by `script/bootstrap` into `Suites/test262` at the same commit JSLexer pins.
Only `test/language` and `test/annexB/language` are run.
`script/test` runs all of it, with no sampling, in about ten seconds.

`Tests/JSParserTests/Test262Tests.swift` parses every test file (not the `_FIXTURE` helpers) in each mode its front matter calls for:

- `flags: [module]`: once, as a Module.
- `flags: [onlyStrict]`: once, as a Script with `"use strict";` in front, as the test262 harness does.
- `flags: [noStrict]` or `[raw]`: once, as a Script, unchanged.
- otherwise: twice, as a Script, unchanged and with `"use strict";` in front.

Each run is scored under one of two ratchets:

- **Reject**: a test with `negative: phase: parse` must throw a `JSSyntaxError`.
- **Parse**: every other test must parse.
  That includes tests whose error comes later (`phase: resolution` or `runtime`).

Both run on ConformanceRunner a directory at a time (`Support/Test262Ratchet.swift`): one row per upstream directory, and one list per directory in `Tests/ExpectedFailures/<Parse or Reject>/test262/test/<directory>.txt`, one run per line (`file.js mode`).
The two ratchets cover the same directories, so `PackageFolders.keepingLists(under:)` keeps their lists apart.
A failure that is not listed fails the test run, and so does a listed run that no longer fails, so the lists only shrink.
After a fix, `CONFORMANCE_RATCHET=tighten script/test` drops the runs that pass, and `CONFORMANCE_RATCHET=record` rewrites the lists; read the diff before committing it.
The directories add up to the report's `test262 parse` and `test262 reject` rows.
Every run is parsed, so each row's upstream total is the runs made.

The front matter is YAML.
`Tests/JSParserTests/Support/YAMLSubsetParser.swift` is a small parser for the subset test262 writes, and `Test262Metadata` reads `flags`, `features`, and `negative` from its result.

Tests for the shape of the tree are fixture files in `Tests/Fixtures/<Topic>/`: a source (`.js` for a Script, `.mjs` for a Module) and the expected dump next to it (`.ast` appended to the name), or the error if the source is invalid.
To add one, add the source, run `JSPARSER_RECORD_FIXTURES=1 script/test` to write the dump, then read it and check it against the specification before committing.
Recording never overwrites an existing dump.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
