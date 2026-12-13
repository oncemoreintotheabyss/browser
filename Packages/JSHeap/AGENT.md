# JSHeap

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

The JavaScript engine's memory: the value type, heap strings and symbols, the atom table, ordinary and array objects with the ECMA-262 internal methods that need no evaluation of user code, function objects and the environments closures keep, and the garbage collector that decides when all of them die.

Typed arrays are here as far as their internal methods need: the bytes of ArrayBuffers and the TypedArray exotic object kind.

Proxies are here as far as their slots go: the Proxy exotic object kind, its [[ProxyTarget]] and [[ProxyHandler]], and walks up a prototype chain that stop at one.

Not here: running functions (the interpreter, `Packages/JSInterpreter/`), built-in constructors (the `ArrayBuffer`, `%TypedArray%`, and `Proxy` built-ins included), a proxy's traps, BigInt arithmetic, and modules. Numeric conversions come from `Packages/JSNumerics/`.

## Contract

Exposed to other packages (the interpreter, built-ins, and Bindings):

- `JSHeap`: a noncopyable struct that owns every cell of one agent. All reading, mutation, and allocation go through it, and its owner passes it `inout`.
- `JSValue`: a 64-bit NaN-boxed value with type tests (`isNumber`, `isObject`, ...) and accessors (`number`, `string`, `object`, ...). It is meaningful only with the heap that made it, like a `NodeID` with its `DOMTree`. Its `==` is bit identity, not any language equality.
- `JSString`, `JSSymbol`, `JSObject`: handles naming one cell each.
- `JSBigInt`: a handle naming one BigInt cell. `makeBigInt(_:)` takes a JSNumerics `BigInteger` and `value(of:)` gives it back; BigInts are interned, so equal values are the same handle and the same `JSValue`.
- Strings: `makeString`, `codeUnits(of:)`, `length(of:)`, `stringsEqual`, `repairedSwiftString(of:)`. Atoms: `atom`, `atomize`, `isAtom`. Symbols: `makeSymbol(description:)`, `description(of:)`.
- Equality and types: `sameValue`, `sameValueZero`, `isStrictlyEqual`, `typeOf`, and `toNumber` for every value but an object.
- Property keys: `PropertyKey`, made from a string with `propertyKey(_:)` (which turns array indices into `.index` keys and everything else into atoms), or `.index(_:)` and `.symbol(_:)`.
- Objects: `makeObject(prototype:)` (OrdinaryObjectCreate), `makeArray(length:prototype:)` (ArrayCreate), `isArray`, `length(ofArray:)`, and the internal methods: `getPrototypeOf`, `setPrototypeOf`, `isExtensible`, `preventExtensions`, `getOwnProperty`, `defineOwnProperty`, `hasProperty`, `get`, `set`, `delete`, `ownPropertyKeys`, plus `createDataProperty`. `PropertyDescriptor` is the spec's descriptor with optional fields.
- The seams for user code: `get` returns `GetResult`, which is a value or a getter for the interpreter to call; `set` returns `SetResult`, which is a Boolean or a setter to call; `hasProperty` returns `HasPropertyResult`. Each walk stops at a proxy, on the chain or as the object itself, and answers `.proxy` with it, for the interpreter to run that proxy's internal method; `set` answers `.defineOnReceiver` when the receiver is a proxy and the write would land on it. `isCompatiblePropertyDescriptor(extensible:_:current:)` is IsCompatiblePropertyDescriptor for a proxy's invariant checks.
- Proxies: `makeProxy(target:handler:call:)` (with `call`, the host function that runs [[Call]] and [[Construct]], exactly when the target is callable), `isProxy`, `proxySlots(of:)` (`ProxySlots`, both nil once revoked), and `revokeProxy`. A proxy's other internal methods are the interpreter's; asked here, a proxy is an empty, non-extensible object with a null prototype. `ObjectOperationError` is what can be thrown without running user code: the RangeError of an invalid array length, the TypeErrors of ToNumber on a Symbol or a BigInt, and `needsPrimitive` where the specification would run ToPrimitive on an object.
- Functions, and the seam for [[Call]] and [[Construct]]: `makeFunction` (ECMAScript function objects, with `FunctionSlots`: the code and realm as the interpreter's indices, [[Environment]], [[HomeObject]], the lexical `this` and `new.target` of an arrow function, and `FunctionFlags`), `makeBoundFunction` (`BoundFunctionSlots`), `makeHostFunction` (`HostFunctionSlots`: a function number in the embedder's table and a data value). `callableSlots(of:)` says what a call would run; the interpreter runs it. `isCallable`, `isConstructor`, and `typeOf` answers `"function"` for all three kinds.
- Environments for captured bindings: `makeEnvironment(parent:slotCount:initialValue:)`, `environmentSlot`, `setEnvironmentSlot`, `parent(ofEnvironment:)`, `copyEnvironment` (CreatePerIterationEnvironment). `JSValue.empty` is public so a slot can be in its temporal dead zone; it must never be stored in a property.
- Inline caches: `shapeID(of:)`, `cacheableProperty(_:_:)` gives a `CachedProperty`, and `cachedValue(of:_:)` and `setCachedValue(_:of:_:)` read and write it, returning nil or false on a miss. The validity rule is on `CachedProperty`: same shape means same slot and attributes for an own data property.
- The register file: `pushRegisters`, `truncateRegisters(to:)`, `registerCount`, `heap[register:]`, all inlinable, over the root stack.
- Host data and tracing for Bindings: `setHostData(_:of:)`, `hostData(of:)`, the `HostTracer` protocol and `HostMarker`, and `collectGarbage(hostTracer:)`.
- Internal slots of built-in objects: `InternalSlots` (a `kind` the interpreter numbers, strong `values`, untraced `positions` for Map and Set lookups, weak-keyed `ephemerons` for WeakMap, WeakSet, and WeakRef, FinalizationRegistry `weakCells` of `WeakCell`, and the `finalized` held values a collection moved out of them), with `internalSlots(of:)`, `setInternalSlots(_:of:)`, and `withInternalSlots(of:_:)` to change them in place.
- ArrayBuffers and typed arrays: `ArrayBufferData` (the bytes, nil once detached, `maxByteLength` of a resizable buffer, `isShared`, and `isImmutable`, over which a typed array's elements are read-only, non-configurable data properties) with `makeArrayBuffer(_:prototype:)`, `arrayBufferData(of:)`, and `withArrayBufferData(of:_:)`; `TypedArrayView` (buffer, `TypedArrayElementType`, byte offset, and a length that is nil when it tracks the buffer) with `makeTypedArray(_:prototype:)`, `typedArrayView(of:)`, `typedArrayLength(of:)` (nil when out of bounds or detached), `isValidIntegerIndex`, `typedArrayElement(_:at:)`, `setTypedArrayElement(_:at:_:)` for a Number, and `setTypedArrayElement(_:at:value:)` for a value of the element type's content type. `TypedArrayElementType` has `size`, `isBigInt` (BigInt64 and BigUint64, whose elements are BigInts), the byte conversions `load(from:at:littleEndian:)` and `store(_:into:at:littleEndian:)` for Numbers, and `loadBits` and `storeBits` for the raw bits, which DataView uses too; `typedArrayValue(ofBits:_:)` and `typedArrayBits(of:_:)` turn bits into a Number or BigInt and back. A typed array's internal methods treat canonical numeric keys as elements; given an object as an element's value (any value but a BigInt, for a BigInt type), they throw `needsNumber` for the interpreter to run ToNumber or ToBigInt once and call again.
- Mapped arguments objects: `makeMappedArguments(prototype:)` makes an arguments exotic object with an empty [[ParameterMap]], and `mapArgument(_:index:toSlot:of:)` maps an index it has as a data property to an environment slot (one environment per object). The interpreter defines the properties; the heap's internal methods do the aliasing.
- The collector: `collectGarbageIfDue()` at safepoints, `collectGarbage()`, and `CollectionPolicy` (`.standard`, `.stress`). Roots: `openRootScope`, `root`, `heap[root]`, `closeRootScope`; `makePersistentRoot`, `value(of:)`, `releasePersistentRoot`; `makeWeakReference(to:)`, `target(of:)`, `releaseWeakReference`.

Consumed: `Packages/JSNumerics/` by relative path, for `stringToNumber`, `toUInt32`, and `BigInteger`.

How the API is shaped, as in `Packages/DOM/`: everything is a method on `JSHeap` that takes the handle it is about. Methods that only read are callable on a borrowed heap; methods that allocate or change cells are `mutating`.

Because `JSHeap` is noncopyable, `#expect(heap.isAtom(string))` does not compile in a test: the macro wants to copy the receiver. Bind the result to a local first.

## Conformance

No upstream suite applies yet: test262 is JavaScript, and nothing here can run it until the interpreter exists. Each internal method is tested against the text of ECMA-262, and each test and algorithm cites its section. When the interpreter can run test262, the object-model folders (`built-ins/Object`, `built-ins/Array`, `language/types`) become the ratchet for this package and the interpreter together.

## Benchmark

`script/benchmark` builds and runs the `JSHeapBenchmark` executable in release mode. It is not part of `script/test`. Pass an item count to change the workload size: `script/benchmark 100000`.

It compares, on the same workload for every candidate in a table:

- Value representations: building an array of a realistic mix of values, moving values between registers, reading numbers, testing for objects, and strict equality.
- Object storage and lifetime: allocating a million four-property objects linked into one shuffled cycle, chasing the links, rewiring references, tracing, dropping half and collecting, and tearing down. It reports bytes per object as measured by the malloc zone, and the lines of unsafe code each candidate needed.
- Property lookup: a dictionary per object, pairs per object, and shapes with and without an inline cache.
- Who owns the heap: a class against a noncopyable struct, behind a call the optimizer cannot see through.
- Roots: a built-in that allocates twice, under each root mechanism, with real collections, and a check of how many results survived.

The candidates check each other's answers before any timing is printed. Re-run it before changing the storage design, and add a candidate there before adopting it.

The object-storage table's last row is not a candidate but `JSHeap` itself, driven through its public API from another module, as the interpreter will drive it. Watch that row when changing anything on a hot path.

## Decisions

Newest first. What was chosen, what was rejected, and why.

All numbers below are from `script/benchmark` on an Apple M1, Swift 6.4.2, release build, 1,000,000 items, best of 5 rounds, nanoseconds per item. A second run and a 100,000-item run gave the same ordering.

### A mapped argument's value lives in its environment slot

A mapped arguments object is a row of kind `mappedArguments` whose [[ParameterMap]] (an environment and a slot per mapped index) is in a side table. A mapped index is an ordinary element whose stored value is ignored while it is mapped: reading it reads the slot, and replacing a data property writes both, so the element holds the last value when deleting, an accessor, or `writable: false` unmaps it. That is observably the specification's map object, without one. Rejected: having the interpreter intercept arguments objects (the reasons typed arrays are here apply, and the interpreter's prototype walks would miss them); and copying values between parameters and elements at each write (a parameter assignment would need to know about the object).

### A proxy is an object kind whose walks stop

A proxy is a row of kind `proxy` or `callableProxy`, with its target and handler in a side table, and every walk up a prototype chain here ([[Get]], [[Set]], [[HasProperty]], and the cycle check of [[SetPrototypeOf]]) checks each object for it and hands the proxy back. A callable proxy's [[Call]] is a host function's slots the interpreter passes in, so calls, `typeof`, and IsConstructor need nothing new. Rejected: a proxy as an ordinary object with internal slots the interpreter recognizes, since the heap's walks would then pass through a proxy on a prototype chain as if it were an empty object; and a precondition failure in a proxy's own internal methods here, since a call site that missed the interpreter's dispatch would then crash rather than see an empty object.

### BigInts are interned cells

A BigInt is a cell of its own arena holding a JSNumerics `BigInteger`, and a weak table from value to cell makes one cell per value, as the atom table does for property keys. So a BigInt `JSValue`'s bits are its value: `===`, SameValue, SameValueZero, and the interpreter's `Map` and `Set` lookups (which canonicalize a key and then compare bits) need no BigInt case. The cost is a hash of the value per BigInt made. Rejected: one cell per result, compared by value (every equality and every keyed collection would need a BigInt branch), and small values inline in the payload (48 bits, but then a value has two encodings unless every operation normalizes; worth it only when profiles show BigInt arithmetic).

The arena and table sit in a class, `BigIntCells`, the one reference type in the heap, because reading a BigInt64Array element makes a BigInt from inside [[Get]] and [[GetOwnProperty]], which are non-mutating. Rejected: making those internal methods mutating (every caller in the interpreter would change for one element type), and returning the element's bits for the caller to wrap (a new case in `GetResult` and in property descriptors).

### Typed arrays are an object kind; their buffers are bytes in a side map

A typed array's numeric keys reach every internal method, through prototype walks too ([[Get]] on an object inheriting from a typed array never looks past it for `"1.5"`), so the kind lives where those walks are: `.typedArray` rows, with the view in a side map keyed by row and each ArrayBuffer's `[UInt8]` in another, both freed with the object. The heap knows only what the internal methods need (where the bytes are, whether the buffer is detached, how long it is now); constructing, detaching, resizing, and transferring are the interpreter's, done by changing `ArrayBufferData`. Rejected: having the interpreter intercept typed arrays before calling the heap (more than a hundred call sites, and the heap's own prototype walks would still treat a typed array as ordinary); a generic "exotic, ask the interpreter" result from every internal method (the same call sites, each handling a new case, for a kind the heap can answer itself without user code); and the bytes as `InternalSlots` values (a `JSValue` per byte, and the heap would have to interpret slots it promises not to).

### Internal slots of built-ins are opaque values in a side map

[[BooleanData]], [[StringData]], [[ErrorData]], [[MapData]], [[WeakRefTarget]], and the rest are one `InternalSlots` per object, in a dictionary keyed by the object's row like host data, freed when the object is swept. The heap traces them but does not know what they mean: the interpreter numbers the kinds. Weakness is the heap's, since only the collector can see it: ephemerons are marked in rounds after everything else (an entry's value is marked once its key is, until a round marks nothing), then entries with dead keys are removed and FinalizationRegistry cells with dead targets move their held values to `finalized` for the interpreter to clean up. Rejected: internal slots as properties under symbols no script can name (the interpreter's stopgap for generators and iterators), since `Reflect.ownKeys` and `Object.getOwnPropertySymbols` would show them, and weakness cannot be expressed that way; a field in every object row (most objects have no internal slots, and the row is already 73 bytes); and a heap type per built-in (the heap would grow with the library).

### Functions and environments are object rows; their slots live in a side table

A function object of any kind is an object row (so it has properties, a shape, and a prototype like any other) whose `callable` field names its internal slots in a side table: `FunctionSlots`, `BoundFunctionSlots`, or `HostFunctionSlots`. The heap does not know what `code`, `realm`, or a host function number mean: the interpreter owns compiled code and realms, and keeps tables they index. A host function is a number, not a Swift closure, so the heap stays plain data and `Sendable`, and so the closures (which take the heap `inout`) never live inside it. Rejected: a closure per host function stored in the heap (a reference type in every function row, and a heap that cannot be `Sendable`).

An environment is an object row too, of kind `environment`: its parent in the prototype field, its slots in the inline slots and the overflow array, no shape. The collector already traces exactly that, so environments cost no new arena, no new sweep, and no new value tag. It is never a language value; the interpreter is the only code that can name one. Rejected: a separate arena of environment rows each holding a Swift array (an allocation and a reference count per environment, measured as 6.6 times slower to allocate than inline slots in the object-storage table); a separate arena with inline slots (the same layout as an object row, duplicated). The interpreter's measurements of closures are in its own `AGENT.md`.

The arrow function's `this` and `new.target` are slots of the function (`lexicalThis`, `lexicalNewTarget`) rather than bindings in an environment, so an arrow function that uses `this` needs no environment at all. A derived class constructor's `this` changes after `super()`; when classes come, arrows inside one must read it from an environment instead.

### The inline cache caches own data properties only

`cacheableProperty` answers only for an own data property of an object in shape mode, and the cache's validity is one comparison of shape numbers, because a shape fixes every own named property's slot and attributes and shapes are never reused. A property found on a prototype is not cacheable yet: validating it needs the receiver's shape, the prototype's identity, and the prototype's shape (the prototype link is in the row, not the shape). Add a `cacheableInheritedProperty` with that three-part check when method calls show up in profiles.

### The real heap, measured against its prototype

The object-storage table's last row is `JSHeap` itself, driven through its public API from the benchmark's module: every property access is a [[Get]] or [[Set]] by key, with the shape lookup and no inline cache.

| `JSHeap` through its public API | Bytes per object | Build | Chase | Rewire | Trace | Drop half and collect |
|---|---:|---:|---:|---:|---:|---:|
| first version | 73 | 1062.9 | 179.6 | 248.1 | 139.8 | 343.9 |
| after the changes below | 73 | 325.5 | 134.0 | 149.3 | 140.5 | 232.7 |
| prototype: index arena, inline slots in the row | 48 | 14.6 | 89.7 | 9.0 | 106.1 | 140.7 |

Build is six [[Set]]s per object and rewire one, so a [[Set]] costs about 55 nanoseconds and a [[Get]] about 20 more than the prototype's raw slot read. What brought it down, found with the Time Profiler, without changing behavior:

- Shape fields are read in place; the shape table's subscript returned a whole `Shape`, retaining and releasing its collections on every lookup.
- A `PropertyKey` is one word, so comparing and hashing it is one word.
- Shapes of up to 8 properties are searched linearly instead of hashed, and each shape checks its first transition before its transition table.
- [[Set]] on an own writable data property of the receiver writes the value directly, and [[Set]] of a new key on an ordinary extensible receiver adds it directly; both are what the specification's longer path computes.
- The collector skips the host-data lookup when no object has host data.

What is left is one shape lookup per access, which is what an inline cache removes: the interpreter should cache (shape, slot) per access site, as the property-lookup table shows (1.1 against 2.6 nanoseconds). Memory is 73 bytes per object against the prototype's 48: the real row also carries kind, extensibility, prototype, and side-table indices.

### Getters and setters are handed back, not called

`get` returns `.callGetter(getter, receiver:)` where OrdinaryGet would call a getter, and `set` returns `.callSetter(setter, receiver:)` where OrdinarySetWithOwnDescriptor would call a setter (the interpreter then treats [[Set]] as true). This package never runs user code, so it cannot hold a value across a safepoint by accident. Rejected: a callback protocol for calling functions. It would let user code run inside an internal method, in the middle of the heap's own bookkeeping.

### ToNumber of an object is the interpreter's

`toNumber` covers every value but an object, and throws `needsPrimitive` for one. ArraySetLength therefore throws `needsPrimitive` when given an object as the new length; the interpreter must perform ToUint32 and ToNumber itself (two observable ToPrimitive calls, in that order) and call again with the Number. For primitives the two conversions are not observable, so one ToNumber serves both.

### An array's `length` lives in its element store

`length` is not a slot in the shape: the element store holds it and whether it is writable, and the storage layer reports it as a non-enumerable, non-configurable data property. So an array's shape describes only its other named properties, and growing an array by an index never touches a shape. The atom `"length"` is made with the first array and is a root from then on. `makeArray` takes its prototype from the caller, because the intrinsics (%Array.prototype%) belong to the realm, which does not exist yet.

### Changing a property's attributes goes to dictionary mode

Rejected for now: "reconfigure" transitions in the shape tree, which would keep frozen and sealed objects shared. `Object.freeze` on a shaped object therefore makes it a dictionary. Add the transition when profiles show frozen objects on hot paths.

### Shapes copy their parent's table

Each shape holds its full key list and the entries alongside, copied from its parent when the transition is first made; past 8 keys it also holds a key-to-position table. Lookup is a scan of at most 8 one-word keys or one hash, listing keys is one array, and the copying is bounded by the 64-property limit. Rejected: walking parent links on every lookup (pointer chasing linear in the property count).

### Exit tests are not used

A test that expects a process to crash (Swift Testing's `#expect(processExitsWith:)`) hung `swift test` on this machine instead of finishing, so the stress mode's trap is not tested by crashing; the tests check instead that a value without a root names a dead row that stays dead.

### Released roots and weak references trap when used

Using a persistent root or weak reference after releasing it, or releasing it twice, is a precondition failure in every build. These are embedder bugs that would otherwise silently name another slot.

### Dead-cell checks are assertions

Chosen: reading, writing, or marking a dead row traps in debug builds, which is where tests and the stress mode run. In release builds a stale index is a bounds-checked read of a dead or reused row: a wrong answer, never memory unsafety.

Rejected for now: a generation count in every value, checked on every access. It would take 16 of the payload's spare bits and a comparison per access. Reconsider if stale values turn up in release builds.

### The atom table is a dictionary keyed by code units

The table maps an atom's code-unit array to its row. The array buffer is shared with the string's row, so an atom is stored once. `atomize` turns an existing string into the atom when there is none yet, without copying it.

### Ideas taken from other engines

No code was copied. Ideas, from public design documents and blog posts:

- NaN-boxing: JavaScriptCore's and SpiderMonkey's descriptions of their value encodings.
- Shapes with transition trees and inline caches validated against a shape: V8's "hidden classes" and SpiderMonkey's shapes.
- A separate indexed-element store that is dense, holey, or a dictionary: V8's "elements kinds".
- Handle scopes: V8's embedder guide. Weak callbacks for wrappers: Blink's Oilpan and V8's embedder tracing, in outline only.
- Latin-1 and two-byte strings, ropes, and an atom table for property keys: V8, JavaScriptCore, and SpiderMonkey ("atoms").

### Threading: one heap per agent, owned, never shared

Chosen: a `JSHeap` belongs to one agent (a window's event loop, or one worker). Because it is a noncopyable struct mutated through `inout`, Swift's exclusivity rules prove at compile time that only one piece of code touches it at a time, with no lock and no run-time check. It can be `Sendable` and still never be shared: noncopyable means it can only be moved to another isolation domain, never duplicated.

`JSValue` and the cell handles are plain bits and `Sendable`, as `NodeID` is; using one with a heap that did not make it is a logic error the heap cannot always detect (see Risks).

Workers each get their own `JSHeap`. Messages between agents are structured clones: serialized out of one heap and deserialized into the other. `SharedArrayBuffer` will need memory outside every heap with atomic access; that is a separate design when it is needed.

Rejected: a heap isolated to an actor. Every access from the interpreter would be an `await` or an `assumeIsolated`, and the interpreter is one long synchronous loop. Rejected: a class marked `@unchecked Sendable` with a lock. It costs on every access and buys nothing, since JavaScript within one agent is single-threaded by definition.

### Strings: flat UTF-16, an atom table for keys, Latin-1 and ropes later

Chosen: a string cell holds its UTF-16 code units in a flat array, so lone surrogates need no special case and `length`, indexing, and `charCodeAt` are what the spec says they are. Property keys that are strings are atoms: string cells entered in the heap's atom table, so comparing two keys is comparing two indices. The atom table is weak: an atom no live cell refers to is dropped when it is swept. Converting from a Swift `String` takes its UTF-16 view; converting to one repairs lone surrogates to U+FFFD, and says so in its name.

Not measured: the representation follows from the spec's UTF-16 semantics, and the costs would be Swift's own array operations. Storing Latin-1 strings in one byte per unit and building concatenations as ropes are storage-private changes for later, behind the same API, when profiles of real pages say they matter. Add them to the benchmark first.

Rejected: Swift `String` as the storage. It is UTF-8 and cannot hold a lone surrogate, and its indexing is not by code unit.

### Object layout: shapes, inline slots, a separate element store

Chosen:

- Named properties are found through a shape: an immutable record of keys, their attributes, and their slot numbers, shared by every object that got the same properties in the same order. Shapes form a transition tree, so building two objects the same way gives them the same shape. Lookup without a cache walks the shape's chain; with an inline cache it is one comparison of shape numbers and a slot read.
- The first four slots live inline in the object's row; the rest in a per-object overflow array in a side table, so rows stay plain bits.
- An object goes to dictionary mode (its own table of keys, no shared shape) when a property is deleted, when a property's attributes change, or when it has more than 64 named properties, so scripts that use objects as maps do not grow the tree without bound.
- An accessor property takes two slots, getter and setter. Attributes (writable, enumerable, configurable) are in the shape entry.
- Keys are an atom (a string) or a symbol. Array indices (canonical numeric strings below 2^32 − 1) never reach the shape: every object, not only arrays, keeps them in a separate element store. It has a dense part, an array with holes for default-attribute data properties, and a sparse dictionary for the rest (other attributes, accessors, and indices more than 1,024 past the end of the dense part); an index is in one or the other. This gives `[[OwnPropertyKeys]]` its spec order for free: indices ascending from the element store, then strings and symbols in creation order from the shape.
- The prototype link is in the object's row, not the shape. An inline cache for a property found on a prototype must therefore check the prototype too; moving the prototype into the shape is a later change if that check shows up.

| Candidate | Bytes per object | Build per object | Lookup |
|---|---:|---:|---:|
| dictionary per object | 328 | 355.7 | 12.4 |
| key-value pairs per object | 167 | 31.0 | 3.0 |
| shapes, uncached lookup | 125 | 109.5 | 2.6 |
| shapes, inline cache | 125 | 109.5 | 1.1 |

Building with shapes costs one transition-table lookup per property; a single-transition fast path is the obvious optimization when it matters. Rejected: a Swift dictionary per object, 5 times slower to look up than an uncached shape and 11 times slower than a cached one, at 2.6 times the memory. Rejected: pairs per object, cheap to build but no inline cache can validate against it, and lookup is linear in the property count.

### Collector: stop-the-world, non-moving mark-sweep, with a write-barrier funnel

Chosen for version one: a full, non-moving mark-sweep collection at a safepoint. Marking uses an explicit stack, never recursion, so deep graphs cannot overflow the native stack. Sweeping puts dead rows on per-kind free lists. A collection is due when the cells allocated since the last one exceed the larger of a minimum and the number that survived it, so the heap may grow to about twice its live size.

What is true now so a generational or incremental collector is possible later:

- Every store of a reference into a cell goes through one internal function. Its barrier is empty today; a generational collector adds its remembered set there, an incremental one its marking barrier, without touching any caller.
- Roots are precise, and every reference lives in a heap array the collector can enumerate (slots, elements, the root stack, persistent roots). No reference hides on the native stack across a safepoint. So a moving collector can later update every reference, which is what compaction and a copying nursery need.

Rejected for now: a moving or generational collector. Either needs the barrier and the precise roots above, which are in place, plus forwarding and a remembered set, which are not worth their complexity before there is an interpreter to measure.

### Roots: collection only at safepoints; a root stack for what crosses one

Chosen: allocation never collects. The collector runs only when its owner calls for it at a safepoint, which the interpreter places where every live value is in its register file: loop back-edges, calls, and returns. So a built-in that allocates and calls no script cannot have a value freed under it, and needs no rooting at all. This is a built-in that allocates twice:

```swift
func makePair(_ heap: inout JSHeap, prototype: JSObject) throws(ObjectOperationError) -> JSObject {
  let pair = heap.makeObject(prototype: prototype)
  let name = heap.makeString("pair")  // cannot collect, so `pair` is safe
  try heap.createDataProperty(pair, heap.propertyKey("name"), .string(name))
  return pair
}
```

A built-in that holds a value across a call into scripts (`Array.prototype.map` holding its result while it calls the callback) reaches a safepoint inside that call, so it must put the value on the heap's root stack first. The root stack is one array that is both the interpreter's register file and the handle stack: a frame is a window of it, and a scope pushes and pops above the current frame.

```swift
let scope = heap.openRootScope()
defer { heap.closeRootScope(scope) }
let result = heap.root(.object(try heap.makeArray(prototype: arrayPrototype)))
for index in 0..<length {
  let mapped = try interpreter.call(callback, &heap, ...)  // may collect
  guard let array = heap[result].object else { break }
  try heap.createDataProperty(array, .index(index), mapped)
}
```

The embedder's long-lived references are persistent roots (an entry in a table with a free list, released explicitly) and weak references (cleared when their target dies). Objects may carry host data, and the embedder may pass a tracer that is called for every marked object that has some, so Bindings can mark what a wrapper keeps alive (see "How the DOM is expected to hold wrappers").

A debug mode collects at every safepoint and never reuses a swept row, and every access to a dead row traps. That turns a value missing from the roots into a deterministic crash in tests instead of a wrong answer.

| Mechanism | Per call, collections included | Results intact |
|---|---:|---:|
| no rooting, collects inside allocation (wrong) | 35.5 | 1022 of 1024 |
| collect only at safepoints | 35.5 | 1024 of 1024 |
| handle scope | 40.3 | 1024 of 1024 |
| scratch register in the register file | 37.1 | 1024 of 1024 |
| pinned handle | 40.4 | 1024 of 1024 |

The cost of any mechanism is small (up to 14% on a call that does almost nothing else); the deciding difference is how many places must remember to use it. The first row shows what happens when one forgets: two of the last 1,024 results were freed while still in use. With collection at safepoints, the only code that must root anything is code that calls into scripts, which is visible at the call site and rarer than code that allocates.

Rejected: handle scopes or pinned handles around every allocation (V8's model). Every built-in pays the discipline, and forgetting one is a silent bug that only a stress mode finds. Rejected: a separate shadow stack. It is the root stack under another name. Rejected: scanning the native stack conservatively. Swift gives no portable access to it and the optimizer may keep values only in registers.

The cost of this choice: a built-in that allocates a great deal without calling scripts cannot free garbage until it returns. Such built-ins (`JSON.parse`, `Array.prototype.join`) mostly allocate what they return, which is live anyway.

### Who owns the heap: a noncopyable struct passed `inout`

| Owner | Allocate, write, read |
|---|---:|
| final class, shared reference | 16.7 |
| noncopyable struct, passed inout | 6.0 |

Chosen: `JSHeap` is a `~Copyable` struct. Built-ins and internal methods take it `inout`. A class's stored properties are checked for exclusive access at run time on every mutation whenever the optimizer cannot see every reference to the object, which is always the case across a call to a built-in: 2.8 times slower here, and 4 times slower in the root benchmark before it was converted. Noncopyable rather than an ordinary struct, because a copy of a heap would duplicate every array and fork the object graph, and the compiler should refuse that rather than allow it silently.

Consequence for the interpreter: keep the heap in a local or an `inout` parameter for the duration of the run loop, not behind a class's property accessed on every instruction.

### Object storage: an index arena of fixed-size rows with inline slots

| Candidate | Bytes per object | Build | Chase | Rewire | Trace | Drop half and collect | Teardown | Unsafe lines |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| ARC classes, tracing cycle collector | 121 | 116.0 | 103.3 | 85.4 | 98.1 | 189.6 | 68.7 | 4 |
| Unmanaged classes, mark-sweep | 76 | 25.1 | 88.2 | 13.1 | 89.5 | 148.0 | 8.0 | 14 |
| index arena, slot array per object | 81 | 86.5 | 161.5 | 25.7 | 153.4 | 263.0 | 13.9 | 0 |
| index arena, shared slot array | 45 | 23.6 | 131.0 | 10.5 | 120.6 | 210.0 | 0.0 | 0 |
| index arena, inline slots in the row | 48 | 13.1 | 79.9 | 8.0 | 93.6 | 127.4 | 0.0 | 0 |
| raw pages, fixed cells, pointer values | 60 | 19.4 | 74.2 | 12.1 | 69.8 | 112.8 | 0.1 | 40 |

Chosen: every object is one fixed-size row in an array owned by the heap, named by its index, and rows never move. A row holds the object's shape, prototype, flags, and its first four slots inline (an `InlineArray`); anything larger lives in side tables indexed from the row. Strings and symbols are rows in arrays of their own. This is the same design `Packages/DOM/` chose for nodes, for the same reasons.

It needs no unsafe code at all: a stale or wrong index is a bounds-checked array access, never undefined behavior. It allocates fastest and rewires fastest of everything measured, is within 10% of raw pages on pointer chasing and 13% on collection, and uses the least memory but one.

Rejected:

- ARC classes with a cycle collector. Slowest nearly everywhere (9 times slower to allocate, 10 times slower to store a reference) at 2.5 times the memory, because every reference store is a retain and a release. And it does not even save the tracing: Swift does not expose reference counts, so a cycle collector cannot find external references the way CPython's does, and needs explicit roots, which makes it a tracing collector running on top of ARC.
- Unmanaged classes with mark-sweep. ARC defeated, but no faster than the arena, and a stale value is a dangling pointer: reading through it is undefined behavior. Every field access in the engine would be unsafe code.
- An arena whose rows each own a Swift array of slots. One allocation per object and two dependent loads per access: 2 times slower than inline slots to chase and 6.6 times slower to allocate.
- An arena with every object's slots in one shared array. No allocation per object, but two dependent loads per access (the row, then its slots) make it 1.6 times slower to chase than inline slots.
- Raw pages of self-allocated cells addressed by pointer, as C and C++ engines do. The fastest tracer (25% faster than the arena), but all of the heap is unchecked pointer arithmetic, and the arena is close enough everywhere else. The heap's API hides the representation, so this can be revisited later behind it if profiles show the tracer is the bottleneck.

### Values: NaN-boxed in 64 bits, with heap indices as payloads

| Candidate | Size | Stride | Build | Move | Sum numbers | Count objects | Compare |
|---|---:|---:|---:|---:|---:|---:|---:|
| NaN-boxed 64 bits, index payload | 8 | 8 | 6.9 | 3.4 | 1.0 | 1.7 | 3.3 |
| enum, class payloads | 9 | 16 | 5.8 | 19.8 | 1.0 | 1.7 | 5.2 |
| enum, index payloads | 9 | 16 | 5.5 | 6.0 | 1.0 | 1.7 | 5.1 |
| tagged 64 bits, int32 inline, boxed doubles | 8 | 8 | 8.4 | 3.1 | 4.4 | 1.7 | 6.0 |

Chosen: `JSValue` is a struct holding one `UInt64`. A Number is stored as its own bits, with every NaN canonicalized to a single positive quiet NaN. Every other value lives in the negative quiet NaN space: the top 13 bits set, a 3-bit tag (undefined, null, boolean, string, symbol, object, BigInt, and an internal "empty" for holes and uninitialized slots), and a payload, which for a cell is its 32-bit row index. The value is trivially copyable, so moving it is a 64-bit copy with no reference counting.

Rejected:

- An enum with class payloads, the idiomatic Swift design. 16 bytes per value, and copying a value that holds an object is a retain plus a release of what it overwrote: 5.8 times slower than NaN-boxing to move values between registers, which is most of what an interpreter does.
- An enum with index payloads. No reference counting, but the tag does not fit beside a double: 16 bytes per value, so twice the memory traffic for registers and slots.
- A tagged word with Int32 inline and every other double boxed in the heap. Reading a Number is 4.4 times slower, and every fractional result of arithmetic would be an allocation and later garbage.

Int32 is not a separate representation for now: every Number is a double, as the spec says. An Int32 fast path is an interpreter optimization that can be added inside the NaN space later.

### Benchmarks live in their own executable target

As in `Packages/DOM/`: `JSHeapBenchmark` is an executable target that the package's tests do not run, and `script/benchmark` runs it in release mode. The prototypes live there, self-contained, so they can be compared with the real heap later without the library depending on them.

## How the DOM is expected to hold wrappers

Not built yet; this is how `Packages/DOM/AGENT.md`'s plan maps onto this design.

- A wrapper is an ordinary object whose host data is its `NodeID`. The DOM never holds a JavaScript value, so there is no cycle between the DOM's storage and the heap.
- Identity: Bindings keeps, per tree, a table from `NodeID` to a weak reference to the wrapper. A dead wrapper reads as nil, and the next access makes a new one.
- Lifetime: during a collection the heap calls Bindings' tracer for each marked object with host data. Bindings looks up that node's tree root, and the first time it sees a root it marks the wrappers of every node in that tree that has one (every node in a tree can reach every other through `parentNode` and `childNodes`). After marking, Bindings knows the set of live tree roots and hands it to `DOMTree` for its sweep.
- Expando properties on a wrapper live on the wrapper object, so they die with it; a node with expandos must therefore keep its wrapper alive, which the tracer does by marking it when its tree is alive. That is a policy for Bindings to decide; the heap only needs to give it the hook.

## Risks

- Forgetting to root a value across a call into scripts. Mitigated by safepoint-only collection (most built-ins never need to root) and the debug mode that collects at every safepoint and traps on dead rows. Not eliminated.
- A `JSValue` used with a heap that did not make it. It names some other heap's row; nothing traps. Bindings and the embedder must keep one heap per agent and never mix values.
- An index reused after a sweep. Outside the debug mode a stale value names whatever was allocated in its row next. That is a logic error, not memory unsafety, but it can confuse objects; the debug mode exists to find these.
- The shape tree is never collected. Dictionary mode bounds it for map-like objects; a page that builds many differently shaped objects grows it. Collecting shapes is the first collector improvement to make if memory profiles show it.
- Rows in one Swift array: growing the array copies every row (amortized), and any accidental copy of the array is a full copy. The heap being noncopyable and passed `inout` keeps the array uniquely referenced.
- The tracer is 25% slower than raw pages. If pause times matter before an incremental collector exists, raw pages behind the same API is the fallback.
