# JSParser

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

JSParser implements the syntactic grammar of ECMAScript ([ECMA-262, "ECMAScript Language: Scripts and Modules"](https://tc39.es/ecma262/#sec-ecmascript-language-scripts-and-modules) and the sections on expressions, statements, functions, and classes it builds on) plus the syntactic parts of Annex B.
It turns the source text of a Script or a Module into a syntax tree, and reports the early errors: the static semantics rules that make a text a `SyntaxError` before any of it runs.

It does not evaluate anything. Regular expression literals are checked by JSRegExp (J7), which `Parser/JSParser+RegularExpressions.swift` calls: their flags and their pattern are early errors, but the tree keeps the literal's text, not JSRegExp's pattern tree.
It does not implement proposals that are not in ECMA-262 (decorators, `import defer`, `import source`).
It resolves names for the compiler (`JSScopeAnalysis`): see "Scope analysis".

## Contract

Everything public is in `Sources/JSParser/` and is a `Sendable` value type.
JSBytecode (J3) is the consumer. JSParser consumes JSLexer (J1), and JSRegExp (J7) for the early errors of regular expression literals.

- `JSParser(source:sourceType:).parse()` returns a `JSSyntaxTree` or throws a `JSSyntaxError` for the first error.
- `JSSyntaxTree` is flat. `nodes` holds every `JSNode`; a node names its children by `JSNodeID` (an index into `nodes`) or `JSNodeList` (a slice of `listItems`). `root` is the `program`. Children come before their parents in `nodes`.
- `JSNode` is a `JSNodeKind` and a `JSSourceRange` (UTF-8 offsets, end exclusive).
- `JSNodeKind` is an enum with one case per node type. Its payloads are only identifiers, lists, small enums, flags, and numbers: no references.
- Identifier names are interned: `identifier(name:)` and `privateName(name:)` carry a `JSNameID` into `names`, and equal names have equal identifiers. `names` also holds BigInt digits and regular expression text, which are not interned.
- String and template values are `JSStringID`s into `strings`, as UTF-16 code units (they may hold lone surrogates).
- Functions of every kind share `JSFunction` (name, parameters, body, `JSFunctionFlags`); classes share `JSClass`.
- `JSSyntaxTree.dump()` is a deterministic text form, for tests and for reading.
- `JSSyntaxError` is a message, a UTF-8 offset, and `isResourceLimit` (true when the source is nested too deeply for the stack).
- `JSScopeAnalysis(tree:)` gives the scopes, bindings, and resolved references of a tree: see "Scope analysis".

### The shape of the tree

The node kinds follow [ESTree](https://github.com/estree/estree), so the tree can be checked against other tools. The differences:

- **Parentheses are kept**: `parenthesizedExpression`. The specification asks whether a target is parenthesized (`(a) = function () {}` does not name the function), and early errors need it.
- **`chainExpression`** wraps a whole optional chain, as in ESTree; `isOptional` marks the links written `?.`.
- **`elision`** is a node, so a list never has holes.
- **Literals are separate kinds** (`numberLiteral`, `stringLiteral`, `bigIntLiteral`, `booleanLiteral`, `nullLiteral`, `regularExpressionLiteral`) instead of one `Literal`.
- **A directive** is an `expressionStatement` with `isDirective`.
- **`export` of a declaration** is `exportDeclaration`; `exportNamedDeclaration` is only the `export { ... }` form.
- **A shorthand property** (`{ a }`) has two `identifier` nodes with the same range, one as key and one as value.
- **`using`** and **`await using`** are `variableDeclaration` kinds.
- **`superExpression`** and **`thisExpression`** are named as expressions; `metaProperty` carries which of the two it is.
- **Patterns**: a pattern that was parsed as an expression (the left of `=`, arrow parameters, the head of `for-in` and `for-of`) is rewritten in place to `arrayPattern`, `objectPattern`, `assignmentPattern`, and `restElement`. In an assignment pattern a target may still be a `memberExpression` or a `parenthesizedExpression` around a simple target.

### Scope analysis

`JSScopeAnalysis(tree:)` is a separate pass over a finished tree, in `Sources/JSParser/Scopes/`. It is a side table keyed by `JSNodeID`, plain data like the tree:

- `scopes`: one `JSScope` per environment the specification creates, with its `JSScopeKind`, the node that opens it, its parent, its `functionScope` (the nearest function boundary), its bindings, and `JSScopeFlags`. `scopes(openedBy:)` finds them from the tree; a named function expression opens two (`functionName`, then `function`).
- `bindings`: one `JSBinding` per name per scope, with its `JSBindingKind`, declaring node, `JSBindingFlags` (`read`, `written`, `captured`), and for a sloppy mode block-level function the `var` that Annex B.3.2 also assigns (`annexBVariable`). `binding(declaredBy:)` finds one from its identifier.
- `references`: one `JSReference` per identifier evaluated as a reference (and per `privateName` in `a.#b` or `#b in a`), with its access (`read`, `write`, `readWrite`), the binding it resolves to or nil for a global, and `isDynamic` when a `with` or a sloppy direct `eval` may intercept it. `reference(at:)` finds one from its node.
- Function boundaries carry what changes how a function is compiled: `usesThis`, `usesSuperProperty`, `usesSuperCall`, `usesNewTarget`, `directEval`, `needsArgumentsObject`, and `parameterExpressions` (the body then has a `functionBody` scope of its own). Arrow functions pass the first five on to the function they take `this` from.
- `dump(tree:)` is a deterministic text form. Fixtures are in `Tests/Fixtures/Scopes/`, with the listing in `.scopes` files; every tree test262 parses is also analyzed, so the analysis cannot trap on anything the parser accepts.

### What the compiler will still need

- Line and column for a node: `JSSourceRange` has only offsets. A line table built from the source is enough.
- Which references to a lexical binding may run before its declaration (temporal dead zone checks). The analysis does not try to prove a check unnecessary.
- A way to parse eval code and `new Function` bodies: a Script whose scope chain continues into the caller's, where `new.target`, `super`, and `arguments` may be allowed. Neither parser nor analysis has such a mode yet.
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
- **Parse**: every other test must parse. That includes tests whose error comes later (`phase: resolution` or `runtime`).

Both run on ConformanceRunner a directory at a time (`Support/Test262Ratchet.swift`): one row per upstream directory, and one list per directory in `Tests/ExpectedFailures/<Parse or Reject>/test262/test/<directory>.txt`, one run per line (`file.js mode`). The two ratchets cover the same directories, so `PackageFolders.keepingLists(under:)` keeps their lists apart.
A failure that is not listed fails the test run, and so does a listed run that no longer fails, so the lists only shrink.
After a fix, `CONFORMANCE_RATCHET=tighten script/test` drops the runs that pass, and `CONFORMANCE_RATCHET=record` rewrites the lists; read the diff before committing it.
The directories add up to the report's `test262 parse` and `test262 reject` rows. Every run is parsed, so each row's upstream total is the runs made.

The front matter is YAML. `Tests/JSParserTests/Support/YAMLSubsetParser.swift` is a small parser for the subset test262 writes, and `Test262Metadata` reads `flags`, `features`, and `negative` from its result.

Tests for the shape of the tree are fixture files in `Tests/Fixtures/<Topic>/`: a source (`.js` for a Script, `.mjs` for a Module) and the expected dump next to it (`.ast` appended to the name), or the error if the source is invalid.
To add one, add the source, run `JSPARSER_RECORD_FIXTURES=1 script/test` to write the dump, then read it and check it against the specification before committing.
Recording never overwrites an existing dump.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **Annex B.3.2 is followed to the letter for a function declared twice in one block.** `{ function f() {} function f() {} }` gets no `var f`, since replacing either with `var f` would be an early error. Engines hoist it anyway. Rejected: copying engine behavior without a test262 test that settles it; revisit when the runtime tests run.
- **A `var` with an initializer, or in a `for-in` or `for-of` head, is also a write reference.** The initializer assigns by name, so it lands on whatever the name resolves to there: a `catch` parameter (`catch (e) { var e = 1 }`) or a `with` object's property. `let`, `const`, and parameters initialize their own binding and are not references.
- **The implicit `arguments` binding exists only if the source uses the identifier `arguments`.** A binding needs a `JSNameID`, and the analysis does not add names to the tree. `needsArgumentsObject` is still set for a function with a direct `eval`, so nothing is lost.
- **A binding is `captured` if a reference from another function boundary uses it, or a direct `eval` can see it.** That is the compiler's question (register or environment); the analysis does not distinguish the two causes. Rejected: a separate `visibleToEval` flag no consumer has asked for.
- **Scopes follow the specification's environments, not one per function.** A named function expression's name, a class's inner name, a `catch` parameter, a `for` head, and the body of a function with parameter expressions each get their own scope, because each can hold a binding that shadows or is shadowed differently (`function f(a = x) { var x }` reads the outer `x`). Blocks always get a scope, even an empty one, so the mapping from node to scope needs no rules.
- **Scope analysis is a pass over the finished tree, not part of the parser.** References can only be resolved once every declaration is known, and arrow parameters are only known to be parameters at the `=>`; a pass over the tree sees both for free and leaves the parser's contract alone. It costs one more walk. Rejected: keeping the parser's own redeclaration scopes (`JSParserScope`), which see declarations but not references, and are torn down as the parse moves on.
- **JSRegExp checks regular expression literals, flags and pattern both.** IsValidRegularExpressionLiteral is `JSRegExpFlags(source:)` and `JSRegExpPattern(source:flags:)` on the literal's text; the error becomes a `JSSyntaxError` at the literal. The tree keeps the text (`regularExpressionLiteral(pattern:flags:)`), and the pattern is parsed again when the literal is evaluated. Rejected: keeping the parser's own flag check (the same rules in two places); storing JSRegExp's tree in the syntax tree (the flat tree's payloads are plain bytes, and the runtime needs the text anyway for `source`). Until JSRegExp existed the parser checked flags itself.
- **The parser checks the stack it has left instead of counting nesting levels.** `checkStackDepth()` compares the address of a local with the thread's stack bounds (`pthread_get_stackaddr_np`) wherever the grammar recurses, and throws a `JSSyntaxError` with `isResourceLimit`. Rejected: a fixed maximum depth (a debug build on a 512 KB secondary thread overflows at about twenty levels, while the main thread could take hundreds; no one number fits). The test262 run uses its own threads with large stacks for the same reason.
- **Early errors about names are found with a scope stack that is thrown away.** Each scope keeps three sets (lexical, `var`, repeatable functions), following the rules of VarDeclaredNames and LexicallyDeclaredNames. It is not the scope analysis the compiler needs; see "What the compiler will need".
- **Function parameters are declared after the directive prologue.** A `"use strict"` in the body applies to the parameters and the name before it, so they are parsed first, then checked and declared once the prologue has been read. A body with `"use strict"` and non-simple parameters is an error, so only plain names are ever rechecked.
- **Cover grammars are parsed as expressions and rewritten in place.** `{ a = 1 }` and `[...a,]` are each valid only on one side of the reinterpretation, so the parser carries two pending error offsets (`JSCoverState`) from the literal up to the place that decides: `=`, `=>`, `in`, `of`, or the end of the expression. An operator applied to the literal decides too. Rejected: parsing twice (once as expression, once as pattern) with backtracking, which is quadratic on nested patterns.
- **An arrow function may only start where an AssignmentExpression starts.** `parseAssignment` records that offset, and the primary expression parser makes an arrow function only at it. Nothing may be applied to an arrow function without parentheses, which each level above checks with one comparison.
- **The parser scans every token as if an expression had just ended, and rescans where one may start.** A `/` or `/=` met where an expression starts is scanned again as a regular expression literal, and the `}` that ends a template substitution as a template continuation. The lexer is a value, so the parser keeps the copy from before the token. This satisfies the lexer's contract (a goal symbol on every call) without the parser having to predict the goal before it has looked at the token. Rejected: choosing the goal up front from the previous token, which is the guessing the lexer's tests had to do.
- **A contextual keyword is syntax only if it is written without escapes**; a reserved word written with escapes is still not an identifier. `JSParser.keyword` returns nil for an escaped word, and `checkIdentifier` looks at the word itself.
- **Errors are a message and an offset, not an enumeration.** Every syntax error is one `SyntaxError` to a script, and only people read the message. Rejected: a `Kind` enum with a case per rule (about a hundred cases that nothing would switch over).
- **The dump is indented text, written by reflection.** `JSSyntaxTreeDumper` reads each case's payload with `Mirror`, so a new node kind needs no dump code and the dump cannot disagree with the enum. Rejected: ESTree JSON (no tool here consumes it, and it needs a serializer per node kind); a hand-written `switch` (eighty cases that would be split across functions to fit the lint limits).
- **The tree follows ESTree's node types, not the specification's productions.** ESTree is what every other JavaScript tool speaks, so trees can be cross-checked, and it is already the shape a compiler wants (one `binaryExpression`, not a chain of fifteen single-child productions). The differences are listed under "The shape of the tree".
- **The tree is flat: nodes in one array, addressed by index.** `JSNodeKind` is an enum whose payloads are plain bytes, so a tree is four arrays, building it allocates nothing per node, walking it costs no retain or release, and it is `Sendable` for free. Rewriting an expression as a pattern is an assignment to one element. Rejected: an indirect enum (one heap box and reference count per node; the plan's Risks section warns about exactly this, and a large script has millions of nodes); classes (the same, plus identity nobody needs); untyped nodes with numbered operand slots (compact, but the compiler would have to know what slot 2 of each kind means).
- **A node is 40 bytes.** `JSNodeID?` costs 8 bytes in a payload because `UInt32` has no spare bit pattern. Rejected for now: a sentinel index for "no node" (24 to 32 bytes per node, but every consumer has to remember to check); revisit if memory for large scripts matters.
- **Identifier names are interned to `JSNameID`.** Comparing names is comparing integers, which is what the early errors and later the compiler do constantly. String values are not interned.
- **test262 runs are named `file.js mode` in the expected-failures lists**, so a test that passes in sloppy mode and fails in strict mode is tracked as exactly that.
- **Front matter is read by a small YAML parser written for the subset test262 uses** (block mappings, block and flow sequences, flow mappings, block scalars, multi-line plain scalars). Rejected: scanning for `flags:` and `negative:` line by line, as JSLexer does (it cannot tell a key from the same text inside a description); a third-party YAML library (no third-party dependencies).
