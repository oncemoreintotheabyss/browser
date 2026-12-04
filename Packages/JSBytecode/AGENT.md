# JSBytecode

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

JSBytecode is the compiler from `JSParser`'s syntax tree and `JSScopeAnalysis` to a register-based bytecode, and the bytecode format itself: instructions, constant and name tables, nested functions, exception handler tables, a line table, and a disassembler for tests.
It decides where every binding lives (a register, an environment slot, or the global environment by name) and which temporal dead zone checks a reference needs.

It does not run anything (that is `Packages/JSInterpreter/`), and it knows nothing of the heap: constants and names are UTF-16 code units the interpreter turns into heap values when it loads the code.

Compiled: every expression and statement of ECMA-262 except those listed under "Not yet", including `var`/`let`/`const` with temporal dead zone checks, labels, `break`/`continue` through `finally` and `for-of`, `switch`, loops with per-iteration bindings, functions and arrows with closures, default and rest parameters, destructuring in declarations, parameters, and assignments, spread, template literals, `try`/`catch`/`finally`, getters and setters and computed keys in object literals, `typeof`, `delete`, `in`, `instanceof`, optional chaining, Annex B block functions, and classes with methods, accessors, static and instance fields, static blocks, `extends`, and `super` calls and properties.

Not yet (each throws a `JSCompileError` naming it, so it is visible in test262 failures): private names, generators, async functions and `await`, `for await`, `using`, tagged templates, `delete super.x`, `with`, modules, and dynamic scoping from a sloppy direct `eval` (a direct `eval` compiles as an ordinary call). Regular expression literals compile to `newRegularExpression`, which the interpreter rejects until JSRegExp exists.

## Contract

Exposed to `Packages/JSInterpreter/`:

- `JSCompiler.compileScript(source:)`, and `compileScript(_:analysis:source:)` for a tree already parsed. Both return a `CodeBlock` or throw (`JSSyntaxError` from the parser, `JSCompileError` from the compiler).
- `CodeBlock`: `kind` (`FunctionKind`), `name`, `flags` (`CodeFlags`: strict, constructor, uses `this`), `length`, `parameterCount`, `registerCount`, `instructions`, `constants` (`Constant`), `names`, nested `functions`, `handlers` (`ExceptionHandler`, innermost first), `lineTable`, `argumentsRegister`, `restRegister`, and a Script's `globals` (`GlobalDeclarations`).
- `Instruction`: one enum case per operation, operands first the destination; `Register`, `Label`, `ConstantIndex`, `NameIndex`, `FunctionIndex`. Each case's comment names what it does; the interpreter cites the specification.
- `LineTable` and `SourceLocation`: the source line and column (UTF-16) of each instruction. `SourceLines` turns the tree's UTF-8 offsets into them.
- `CodeBlock.disassembly()`: a deterministic text form.

The frame layout is part of the contract: register 0 is the callee, 1 is `this`, then one register per positional parameter (`parameterCount`), then locals and temporaries up to `registerCount`. A call instruction names the first of a run of registers holding the callee, `this`, and the arguments; the interpreter starts the callee's frame on that run, so arguments are never copied. Every register past the arguments starts undefined.

Consumed: `Packages/JSParser/` by relative path.

## Conformance

The compiler is tested two ways:

- `Tests/Fixtures/<Topic>/*.js` with the expected disassembly beside each (`.js.bytecode`). Add a source, run `JSBYTECODE_RECORD_FIXTURES=1 script/test` to write its disassembly, and read it before committing: recording never overwrites an existing one.
- test262 through the interpreter, which is where the behavior is checked: see `Packages/JSInterpreter/AGENT.md`.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **A class is a handful of instructions around ordinary functions.** `createClass` makes the prototype and the constructor from the superclass (ClassDefinitionEvaluation steps 5 to 18); methods and accessors are closures defined with `defineClassMethod`, which sets [[HomeObject]]. Each field initializer and static block is a method of its own, compiled from the element's `classField` or `staticBlock` scope, which the analysis already treats as a function boundary; instance fields become an array of keys and initializers that `setClassFields` stores on the constructor and `initializeFields` runs, and static elements run in order once the class's own name is bound. A derived constructor's `this` starts empty, so reading it before `super()` is a temporal dead zone check like any other. A default constructor is a three-instruction code block; a derived one receives its arguments as a rest array and passes them to `super` without the array iterator, as the specification requires. Rejected: a class instruction that does everything (one opcode with a variable number of operands, and nothing to reuse for object literal methods).
- **A Script's top-level bindings are always reached by name.** `var` and functions are properties of the global object and `let`, `const`, and `class` are in the realm's global declarative record, so later scripts (a REPL's next line, the next `<script>`) see them. Rejected: registers or slots for a Script's own uses of its top-level `let`, which would be faster but would need the global record to share storage with the frame.
- **A direct `eval` compiles as an ordinary call.** The analysis already treats everything a direct `eval` could see as captured; what is missing is a parse mode for eval code (see JSParser's "What the compiler will still need"). Until then `eval(...)` behaves as an indirect eval would.
- **Iterator closing on exceptions is a handler around the body.** `for-of` and array patterns put an exception handler around the code that runs while the iterator is open; it closes the iterator and rethrows. `break`, `continue` to an outer loop, and `return` close it on their way out through the control stack. The interpreter marks a record done before calling `return`, so a `return` that throws is never called twice.
- **`finally` is one copy of the block with a completion kind and value in two registers.** Falling out of the `try`, an exception, and each distinct `break`, `continue`, or `return` that crosses the `finally` set the kind and jump in; after the block a dispatch rethrows, returns, or finishes the jump (through outer `finally` blocks in turn). Rejected: copying the `finally` block onto every exit path, which multiplies code by the number of exits and nests badly.
- **A temporal dead zone check is elided when the reference is in the same function as the binding, starts after the binding's declaration ends, and the binding is not in a `switch`.** Straight-line code in one function cannot reach a statement of a block without running the declarations before it in that block, and a loop starts the block over; a `switch` can jump past a declaration to a later case, and another function can run at any time. The declaration's end is the declarator's (so `let x = x` is checked), the class's, or for a `for-in`/`for-of` head the end of the right-hand side. Parameters of a list with defaults or patterns follow the same rule, each initialized at the end of its element. Only bindings with a checked reference are set to empty on entry. A closure that reads a `let` declared before the closure was made still checks: proving that needs to know the closure cannot run earlier, which is a later optimization.
- **Bindings live in registers unless captured.** The scope analysis marks a binding captured when another function (or a direct `eval`) uses it; captured bindings get a slot in an environment their scope makes on entry, and everything else is a register of the frame. A named function expression's own name is the callee register unless captured. Each scope's environment is kept in a register of its own, so reaching a slot in the same function is one instruction with no walk, an exception needs no environment restored, and leaving a block needs no instruction; a slot of an enclosing function is reached from the callee's [[Environment]] by a parent count fixed at compile time. Rejected: one environment per function holding every captured binding (block-scoped closures in loops need a fresh environment per iteration anyway), and environments for every scope (most locals are never captured, and a register is far cheaper than a slot).
- **Registers are allocated as a stack.** Locals of a scope are allocated on entry and freed on exit; temporaries above them are freed after each statement or operand. A call's callee, `this`, and arguments are allocated as one run at the top, which makes the callee's frame start there without copying. An operand that is a variable kept in a register is used in place unless something evaluated before the value is used may assign to it (any assignment or update in the source range of the later operands, a conservative test found by binary search over their start offsets).
- **The instruction encoding is a Swift enum with register, label, and table-index payloads of at most 8 bytes (12 bytes per instruction in an array).** Measured in `Packages/JSInterpreter/`'s benchmark, a counting loop over the real heap's register file: an enum switch took 14.4 ns per iteration against 16.2 for fixed-width words (an opcode byte and three 16-bit operands, with numbers in a constant pool), and the enum is checked by the compiler. Numbers that are not small integers go through the constant pool so no payload needs 8-byte alignment.
- **Register-based, not stack-based.** The same loop took 5 register instructions and 14.4 ns per iteration against 13 stack instructions and 26.6 ns. A Swift switch dispatch, a bounds check, and a write to the register file cost about the same per instruction either way, so fewer instructions win; a stack machine's shorter encodings matter less when instructions are a fixed-size enum anyway. Rejected: a stack machine, which is simpler to compile to but leaves the interpreter executing twice as many instructions.
- **Lint limits shape the dispatch, and the bytecode does not care.** A function body may be 50 lines, so the interpreter's switch is split: the hottest instructions in the run loop's own switch, the rest behind its `default`. An enum of enums (one case per group) was measured at 17.1 to 20.0 ns per iteration against 14.4 for a flat enum, so the instruction set stays one flat enum.

### Ideas taken from other engines

No code was copied. Ideas, from public design documents and talks: register machines with the call's arguments at the top of the caller's window (Lua 5's virtual machine paper, and JavaScriptCore's and V8 Ignition's register bytecodes), and exception handler tables as ranges of instructions (JavaScriptCore, SpiderMonkey, and the JVM).
