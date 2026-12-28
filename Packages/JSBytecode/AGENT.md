# JSBytecode

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

JSBytecode is the compiler from `JSParser`'s syntax tree and `JSScopeAnalysis` to a register-based bytecode, and the bytecode format itself: instructions, constant and name tables, nested functions, exception handler tables, a line table, and a disassembler for tests.
It decides where every binding lives (a register, an environment slot, or the global environment by name) and which temporal dead zone checks a reference needs.

It does not run anything (that is `Packages/JSInterpreter/`), and it knows nothing of the heap: constants and names are UTF-16 code units the interpreter turns into heap values when it loads the code.

Compiled: every expression and statement of ECMA-262, including `var`/`let`/`const` with temporal dead zone checks, labels, `break`/`continue` through `finally` and `for-of`, `switch`, loops with per-iteration bindings, functions and arrows with closures, default and rest parameters, destructuring in declarations, parameters, and assignments, spread, template literals and tagged templates, `try`/`catch`/`finally`, getters and setters and computed keys in object literals, `typeof`, `delete`, `in`, `instanceof`, optional chaining, `with`, Annex B block functions, and classes with methods, accessors, static and instance fields, static blocks, `extends`, `super` calls and properties, and private names (fields, methods, accessors, static elements, and `#x in`), generators with `yield` and `yield*`, async functions, arrow functions, and methods with `await`, and async generator functions and methods with `await`, `yield`, and `yield*`, and `for await`.

`delete super.x` evaluates the super reference and then throws a ReferenceError with `throwReferenceError`.
A statement list (a block, a function body, a static block, a module, a `switch`'s clauses, a `for` head, or a `for-of` iteration) with a `using` declaration keeps a DisposeCapability in a register (`newDisposeCapability`), adds each value to it (`addDisposableResource`), and disposes it on every way out as a `finally` block would run (`disposeResources`, or `disposeResourcesAfterThrow` for a throw).
With an `await using` among them, values with the async-dispose hint go in with `addAsyncDisposableResource`, and `disposeResourcesAsync` or `disposeResourcesAsyncAfterThrow` gives a promise the code awaits, or undefined when the capability is empty, so that nothing is awaited.
`import()` compiles to `importCall`, `import.defer()` to `importDeferCall`, `import.source()` to `importSourceCall`, and `import.meta` to `loadImportMeta`, all left to the interpreter.
A Module compiles with `JSCompiler.compileModule`: strict, `this` undefined, and always run as an async function's body, so top-level `await` works and its evaluation is a promise.
Its top-level bindings, imports included, all live in the module environment, which is the code's [[Environment]]: the interpreter makes and fills it before the body runs, from `CodeBlock.module`.
An import is read with `getImport` after `getSlot`, and assigning to one throws a TypeError.
A function with a sloppy direct `eval` keeps the `var`s and functions eval code declares in it in an eval variables object, in one more slot of its variable scope's environment; a reference that passes that scope asks the object first, as it asks a `with` object, but a function found there is called with `this` undefined.
Regular expression literals compile to `newRegularExpression`, which the interpreter rejects until JSRegExp exists.

## Contract

Exposed to `Packages/JSInterpreter/`:

- `JSCompiler.compileScript(source:)`, and `compileScript(_:analysis:source:)` for a tree already parsed.
- `JSCompiler.compileIndirectEval(_:analysis:source:)`: a Script tree as indirect eval code, whose lexical declarations (and in strict mode all of them) are its own and whose `globals` (`isEval` set) are only its sloppy mode `var` and function names.
- `JSCompiler.compileDirectEval(_:analysis:source:site:)`: a Script tree as direct eval code at a `DirectEvalSite`, strict if it or its caller is; names its own scopes do not declare reach the caller's bindings through the slots the site lists, past the caller's `with` objects, then the global environment.
  It runs as an arrow function made at the call would: its [[Environment]] is the environment in the site's register.
  Sloppy `var` and function declarations are global when the site's `declaresVariablesGlobally` is set; otherwise each is the caller's binding of the name or, declared by `evalVariables` and `declareEvalVariable`, a property of the eval variables object of the site scope that has `evalVariablesSlot`.
  A sloppy `var` or function name that a lexical binding between the call and the variable environment has, or, in a parameter list, a parameter or `arguments` has, is a `JSCompileError` with `isSyntaxError` set (EvalDeclarationInstantiation), which the interpreter throws as a SyntaxError.
- `JSCompiler.compileModule(_:analysis:source:)`: a Module tree, whose code runs with the module environment as its [[Environment]].
  All four return a `CodeBlock` or throw (`JSSyntaxError` from the parser, `JSCompileError` from the compiler).
- `ModuleDeclarations`, a Module's `CodeBlock.module`: [[RequestedModules]] (`ModuleRequest`, with attributes and `isDeferred` for `import defer`, the same module imported both ways being two requests), the import entries, local, indirect, and star exports (ParseModule's tables, with a local export of an import already made indirect), each local binding's slot, and for InitializeEnvironment the slot count, the `var` slots, the top-level functions (`ModuleFunction`: a nested function and its slot), and [[HasTLA]].
- `CodeBlock`: `kind` (`FunctionKind`), `name`, `sourceText` (`SourceText`, the function's [[SourceText]]: a UTF-16 range of the whole source, which every code block compiled from it shares; a method's starts at its MethodDefinition, a class constructor's is the whole class, and a Script, Module, eval code, field initializer, or static block has none), `flags` (`CodeFlags`: strict, constructor, uses `this`, derived, async, mapped arguments), `length`, `parameterCount`, `registerCount`, `instructions`, `constants` (`Constant`: a Number, a string's code units, or a BigInt literal's digits and radix, which the interpreter turns into a value with JSNumerics' `bigIntLiteralValue`), `names`, `templates` (`TemplateStrings`, one per tagged template site), nested `functions`, `handlers` (`ExceptionHandler`, innermost first), `strictRanges` (`InstructionRange`s: in sloppy code, a class's instructions, which are strict mode code), `lineTable`, `argumentsRegister`, `restRegister`, `thisCellRegister` (a derived constructor's, when arrow functions or direct eval code inside use `this`: where the interpreter keeps the cell of the `this` binding they share, marked `sharesThis` in their flags), a Script's `globals` (`GlobalDeclarations`), and `directEvalSites`.
- `DirectEvalSite`: for each `directEval` or `directEvalWithSpread` instruction (a call written `eval(...)`, not optional), the caller's strictness, the register holding its innermost environment, and that environment chain's scopes innermost first (`DirectEvalScope`: a `with`, or the `DirectEvalBinding`s in its slots, each a name, a slot, and a `DirectEvalBindingKind`).
  A class's private names are among them, named with their `#`, so the interpreter can give them to the parser as `JSEvalOptions.privateNames` and eval code reaches them through their slots.
  Also whether the call is in tail position, whether the caller's variable environment is global, and `DirectEvalAllowances`: what the caller's function lets eval code contain, for `JSEvalOptions`.
- `Instruction`: one enum case per operation, operands first the destination; `Register`, `Label`, `ConstantIndex`, `NameIndex`, `FunctionIndex`.
  Each case's comment names what it does; the interpreter cites the specification.
- `LineTable` and `SourceLocation`: the source line and column (UTF-16) of each instruction.
  `SourceLines` turns the tree's UTF-8 offsets into them.
- `CodeBlock.disassembly()`: a deterministic text form.

The frame layout is part of the contract: register 0 is the callee, 1 is `this`, then one register per positional parameter (`parameterCount`), then locals and temporaries up to `registerCount`.
A call instruction names the first of a run of registers holding the callee, `this`, and the arguments; the interpreter starts the callee's frame on that run, so arguments are never copied.
Every register past the arguments starts undefined.

Consumed: `Packages/JSParser/` by relative path.

## Conformance

The compiler is tested two ways:

- `Tests/Fixtures/<Topic>/*.js` with the expected disassembly beside each (`.js.bytecode`).
  Add a source, run `JSBYTECODE_RECORD_FIXTURES=1 script/test` to write its disassembly, and read it before committing: recording never overwrites an existing one.
- test262 through the interpreter, which is where the behavior is checked: see `Packages/JSInterpreter/AGENT.md`.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
