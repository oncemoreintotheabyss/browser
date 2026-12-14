# Global bindings have inline caches too

A `getGlobal` or `setGlobal` caches the slot of the realm's hidden declarative-record object or of the global object, checking the hidden one first so a lexical binding wins.
A cached global-object slot stays right because the hidden object only gains names in `declareGlobals`, which empties every cache.
A binding in its temporal dead zone holds `JSValue.empty` in the hidden object (never a language-visible property) and a constant is read-only there, so neither needs a side table.
Measured: a loop at a Script's top level went from 146.5 to 89.3 ns per iteration, and `fib(25)` from 256.7 to 195.1 ns per call.
