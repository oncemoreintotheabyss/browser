# A legacy platform object refuses a non-configurable definition

Legacy platform objects are JavaScript Proxies, and a Proxy's `defineProperty` trap that returns true for a descriptor with `configurable: false` fails ECMAScript's invariant check unless the target has that property as non-configurable.
Web IDL has an object with an indexed or named setter ignore `writable`, `enumerable`, and `configurable` and run the setter, so `Object.defineProperty(select, "0", { value: option, configurable: false })` should add the option but throws a TypeError here.
Rejected: defining a non-configurable property on the target to satisfy the invariant, since the object would then keep a stale value and could never change it again.
Rejected: platform objects made through JavaScriptCore's C API class definitions, which give no hook for `defineProperty`.
The wpt webidl subtests that define with `configurable: false` (on a select and on a dataset) stay on the expected-failure list.
