# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- Added generators: generator objects that hold a suspended frame, %GeneratorPrototype% with `next`, `return`, and `throw`, and %IteratorPrototype%.

- Added the few Math functions the harness and the language tests use, and `isNaN` and `isFinite`.

- Added classes: `createClass`, class methods, fields and [[Fields]], derived constructors with `super()`, and `super` property access.

- Added inline caches for global bindings and made calls about 40% cheaper.
- Added the benchmark: small programs from source to result, and the dispatch prototypes behind the bytecode's design.
- Added the test262 `test/language` run with expected-failure lists per directory, and `$262`.
- Added the minimal intrinsics: Object, Function, Array, Error and the NativeErrors, String, Number, Boolean, Symbol, and `print`.
- Added the run loop: frames in the register file, calls without native recursion, exceptions with handler tables, safepoints, inline caches, realms and the global environment, and the abstract operations the bytecode needs.
- Generated the JSInterpreter package.
