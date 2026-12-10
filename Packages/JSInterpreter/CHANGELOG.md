# Changelog

Newest first: add new entries at the top of their section.

## Unreleased

- RegExp objects on JSRegExp's matcher, regular expression literals, and the String methods that use them.
- Map, Set with the set methods, WeakMap, WeakSet, WeakRef, and FinalizationRegistry, with runFinalizationCleanup for embedders.
- Array's remaining functions and methods with Array Iterators on internal slots, the rest of Math, and JSON.
- Object's remaining functions, Object.prototype's Annex B accessors, Reflect, and the Function constructor.
- Boolean, Number, Symbol, and String objects with real internal slots; the Number, Symbol, and String constructors and prototypes; AggregateError, Error.isError, and [[ErrorData]] on every error; parseInt and parseFloat.
- An object assigned to an array's length is converted to a Number, as ArraySetLength does, instead of throwing.
- test262's test/built-ins runs through the interpreter with a ratchet of expected failures; script/test takes directories to run only those.
- Built-in loops over array-likes count toward the step limit, and indices past the largest array index are string keys.
- Added generators: generator objects that hold a suspended frame, %GeneratorPrototype% with `next`, `return`, and `throw`, and %IteratorPrototype%.

- Added the few Math functions the harness and the language tests use, and `isNaN` and `isFinite`.

- Added classes: `createClass`, class methods, fields and [[Fields]], derived constructors with `super()`, and `super` property access.

- Added inline caches for global bindings and made calls about 40% cheaper.
- Added the benchmark: small programs from source to result, and the dispatch prototypes behind the bytecode's design.
- Added the test262 `test/language` run with expected-failure lists per directory, and `$262`.
- Added the minimal intrinsics: Object, Function, Array, Error and the NativeErrors, String, Number, Boolean, Symbol, and `print`.
- Added the run loop: frames in the register file, calls without native recursion, exceptions with handler tables, safepoints, inline caches, realms and the global environment, and the abstract operations the bytecode needs.
- Generated the JSInterpreter package.
