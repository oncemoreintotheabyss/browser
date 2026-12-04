# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- Added generators: generator functions and methods, `yield`, and resumption with `next`, `throw`, and `return`.

- Added classes: methods, accessors, fields, static blocks, `extends`, and `super`; object literal methods get a [[HomeObject]].

- Added the compiler from `JSParser`'s tree and scope analysis: binding placement in registers, environment slots, or the global environment; temporal dead zone checks with elision; every expression and statement but classes, generators, async functions, `with`, and modules.
- Added the bytecode format: `Instruction`, `CodeBlock` with constant, name, function, exception handler, and line tables, and a disassembler.
- Generated the JSBytecode package.
