# JSHeap

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

The JavaScript engine's memory: the value type, heap strings and symbols, the atom table, ordinary and array objects with the ECMA-262 internal methods that need no evaluation of user code, function objects and the environments closures keep, and the garbage collector that decides when all of them die.

Typed arrays are here as far as their internal methods need: the bytes of ArrayBuffers and the TypedArray exotic object kind.

Proxies are here as far as their slots go: the Proxy exotic object kind, its [[ProxyTarget]] and [[ProxyHandler]], and walks up a prototype chain that stop at one.

Not here: running functions (the interpreter, `Packages/JSInterpreter/`), built-in constructors (the `ArrayBuffer`, `%TypedArray%`, and `Proxy` built-ins included), a proxy's traps, BigInt arithmetic, and modules.
Numeric conversions come from `Packages/JSNumerics/`.

## Contract

Exposed to other packages (the interpreter, built-ins, and Bindings):

- `JSHeap`: a noncopyable struct that owns every cell of one agent.
  All reading, mutation, and allocation go through it, and its owner passes it `inout`.
- `JSValue`: a 64-bit NaN-boxed value with type tests (`isNumber`, `isObject`, ...) and accessors (`number`, `string`, `object`, ...).
  It is meaningful only with the heap that made it, like a `NodeID` with its `DOMTree`.
  Its `==` is bit identity, not any language equality.
- `JSString`, `JSSymbol`, `JSObject`: handles naming one cell each.
- `JSBigInt`: a handle naming one BigInt cell.
  `makeBigInt(_:)` takes a JSNumerics `BigInteger` and `value(of:)` gives it back; BigInts are interned, so equal values are the same handle and the same `JSValue`.
- Strings: `makeString`, `codeUnits(of:)`, `length(of:)`, `stringsEqual`, `repairedSwiftString(of:)`.
  Atoms: `atom`, `atomize`, `isAtom`.
  Symbols: `makeSymbol(description:)`, `description(of:)`.
- Equality and types: `sameValue`, `sameValueZero`, `isStrictlyEqual`, `typeOf`, and `toNumber` for every value but an object.
  `markHTMLDDA(_:)` gives an object Annex B's [[IsHTMLDDA]] slot (`document.all`'s quirk), which `isHTMLDDA(_:)` reads and `typeOf` answers "undefined" for; ToBoolean and IsLooselyEqual are the interpreter's.
- Property keys: `PropertyKey`, made from a string with `propertyKey(_:)` (which turns array indices into `.index` keys and everything else into atoms), or `.index(_:)` and `.symbol(_:)`.
- Objects: `makeObject(prototype:)` (OrdinaryObjectCreate), `makeArray(length:prototype:)` (ArrayCreate), `isArray`, `length(ofArray:)`, and the internal methods: `getPrototypeOf`, `setPrototypeOf`, `isExtensible`, `preventExtensions`, `getOwnProperty`, `defineOwnProperty`, `hasProperty`, `get`, `set`, `delete`, `ownPropertyKeys`, plus `createDataProperty`.
  `PropertyDescriptor` is the spec's descriptor with optional fields.
- The seams for user code: `get` returns `GetResult`, which is a value or a getter for the interpreter to call; `set` returns `SetResult`, which is a Boolean or a setter to call; `hasProperty` returns `HasPropertyResult`.
  Each walk stops at a proxy, on the chain or as the object itself, and answers `.proxy` with it, for the interpreter to run that proxy's internal method; `set` answers `.defineOnReceiver` when the receiver is a proxy and the write would land on it.
  `isCompatiblePropertyDescriptor(extensible:_:current:)` is IsCompatiblePropertyDescriptor for a proxy's invariant checks.
- Proxies: `makeProxy(target:handler:call:)` (with `call`, the host function that runs [[Call]] and [[Construct]], exactly when the target is callable), `isProxy`, `proxySlots(of:)` (`ProxySlots`, both nil once revoked), and `revokeProxy`.
  A proxy's other internal methods are the interpreter's; asked here, a proxy is an empty, non-extensible object with a null prototype.
  `ObjectOperationError` is what can be thrown without running user code: the RangeError of an invalid array length, the TypeErrors of ToNumber on a Symbol or a BigInt, and `needsPrimitive` where the specification would run ToPrimitive on an object.
- Functions, and the seam for [[Call]] and [[Construct]]: `makeFunction` (ECMAScript function objects, with `FunctionSlots`: the code and realm as the interpreter's indices, [[Environment]], [[HomeObject]], the lexical `this` and `new.target` of an arrow function, and `FunctionFlags`), `makeBoundFunction` (`BoundFunctionSlots`), `makeHostFunction` (`HostFunctionSlots`: a function number in the embedder's table and a data value).
  `makeFunction(_:prototype:length:name:keys:)` makes an ECMAScript function with its `length` and `name` already on it, on a shape found once (`FunctionPropertyKeys`).
  `callableSlots(of:)` says what a call would run; the interpreter runs it.
  `isCallable`, `isConstructor`, and `typeOf` answers `"function"` for all three kinds.
- Environments for captured bindings: `makeEnvironment(parent:slotCount:initialValue:)`, `environmentSlot`, `setEnvironmentSlot`, `parent(ofEnvironment:)`, `copyEnvironment` (CreatePerIterationEnvironment).
  `JSValue.empty` is public so a slot can be in its temporal dead zone; it must never be stored in a property.
- Inline caches: `shapeID(of:)`, `cacheableProperty(_:_:)` gives a `CachedProperty`, and `cachedValue(of:_:)` and `setCachedValue(_:of:_:)` read and write it, returning nil or false on a miss.
  The validity rule is on `CachedProperty`: same shape means same slot and attributes for an own data property.
  An object in dictionary mode (the global object, with more than 64 properties) is cached by the key's position in its dictionary, and a hit checks the key and attributes there.
  `cacheableInheritedProperty(_:_:)` caches a data property found on the receiver's prototype or one link further, never writable; `cachedValue` then also checks the receiver's shape and kind and each prototype link.
  `cacheableInheritedAccessor(_:_:)` caches an accessor found the same way, an entry with `isAccessor`, and `cachedGetter(of:_:)` gives its getter (undefined if it has none) for the interpreter to call; `cachedValue` misses on it.
- The register file: `pushRegisters`, `truncateRegisters(to:)`, `registerCount`, `heap[register:]`, all inlinable, over the root stack.
- Inline caches for a write that adds a property: `cacheableAddition(_:_:)`, asked before the write, gives a `CachedAddition` (the receiver's shape before and after, the slot, and up to three prototypes with their shapes), and `addCachedProperty(_:to:_:)` adds the property to another receiver, returning false on a miss.
- Host data and tracing for Bindings: `setHostData(_:of:)`, `hostData(of:)`, the `HostTracer` protocol and `HostMarker`, and `collectGarbage(hostTracer:)`.
- Internal slots of built-in objects: `InternalSlots` (a `kind` the interpreter numbers, strong `values`, untraced `positions` for Map and Set lookups, weak-keyed `ephemerons` for WeakMap, WeakSet, and WeakRef, FinalizationRegistry `weakCells` of `WeakCell`, and the `finalized` held values a collection moved out of them), with `internalSlots(of:)`, `setInternalSlots(_:of:)`, and `withInternalSlots(of:_:)` to change them in place.
- ArrayBuffers and typed arrays: `ArrayBufferData` (the bytes, nil once detached, `maxByteLength` of a resizable buffer, `isShared`, and `isImmutable`, over which a typed array's elements are read-only, non-configurable data properties) with `makeArrayBuffer(_:prototype:)`, `arrayBufferData(of:)`, and `withArrayBufferData(of:_:)`; a SharedArrayBuffer's `sharedBlock`, a `SharedDataBlock` other heaps can hold too (`ArrayBufferData(sharedBlock:maxByteLength:)`), whose `withCriticalSection` gives its bytes and its `SharedWaiter` list under its lock, and waits for a notification; `TypedArrayView` (buffer, `TypedArrayElementType`, byte offset, and a length that is nil when it tracks the buffer) with `makeTypedArray(_:prototype:)`, `typedArrayView(of:)`, `typedArrayLength(of:)` (nil when out of bounds or detached), `isValidIntegerIndex`, `typedArrayElement(_:at:)`, `setTypedArrayElement(_:at:_:)` for a Number, and `setTypedArrayElement(_:at:value:)` for a value of the element type's content type.
  `TypedArrayElementType` has `size`, `isBigInt` (BigInt64 and BigUint64, whose elements are BigInts), the byte conversions `load(from:at:littleEndian:)` and `store(_:into:at:littleEndian:)` for Numbers, and `loadBits` and `storeBits` for the raw bits, which DataView uses too; `typedArrayValue(ofBits:_:)` and `typedArrayBits(of:_:)` turn bits into a Number or BigInt and back.
  A typed array's internal methods treat canonical numeric keys as elements; given an object as an element's value (any value but a BigInt, for a BigInt type), they throw `needsNumber` for the interpreter to run ToNumber or ToBigInt once and call again.
- Mapped arguments objects: `makeMappedArguments(prototype:)` makes an arguments exotic object with an empty [[ParameterMap]], and `mapArgument(_:index:toSlot:of:)` maps an index it has as a data property to an environment slot (one environment per object).
  The interpreter defines the properties; the heap's internal methods do the aliasing.
- The collector: `collectGarbageIfDue()` at safepoints, `collectGarbage()`, and `CollectionPolicy` (`.standard`, `.stress`).
  Roots: `openRootScope`, `root`, `heap[root]`, `closeRootScope`; `makePersistentRoot`, `value(of:)`, `releasePersistentRoot`; `makeWeakReference(to:)`, `target(of:)`, `releaseWeakReference`.

Consumed: `Packages/JSNumerics/` by relative path, for `stringToNumber`, `toUInt32`, and `BigInteger`.

How the API is shaped, as in `Packages/DOM/`: everything is a method on `JSHeap` that takes the handle it is about.
Methods that only read are callable on a borrowed heap; methods that allocate or change cells are `mutating`.

Because `JSHeap` is noncopyable, `#expect(heap.isAtom(string))` does not compile in a test: the macro wants to copy the receiver.
Bind the result to a local first.

## Conformance

No upstream suite applies yet: test262 is JavaScript, and nothing here can run it until the interpreter exists.
Each internal method is tested against the text of ECMA-262, and each test and algorithm cites its section.
When the interpreter can run test262, the object-model folders (`built-ins/Object`, `built-ins/Array`, `language/types`) become the ratchet for this package and the interpreter together.

## Benchmark

`script/benchmark` builds and runs the `JSHeapBenchmark` executable in release mode.
It is not part of `script/test`.
Pass an item count to change the workload size: `script/benchmark 100000`.

It compares, on the same workload for every candidate in a table:

- Value representations: building an array of a realistic mix of values, moving values between registers, reading numbers, testing for objects, and strict equality.
- Object storage and lifetime: allocating a million four-property objects linked into one shuffled cycle, chasing the links, rewiring references, tracing, dropping half and collecting, and tearing down.
  It reports bytes per object as measured by the malloc zone, and the lines of unsafe code each candidate needed.
- Property lookup: a dictionary per object, pairs per object, and shapes with and without an inline cache.
- Who owns the heap: a class against a noncopyable struct, behind a call the optimizer cannot see through.
- Roots: a built-in that allocates twice, under each root mechanism, with real collections, and a check of how many results survived.

The candidates check each other's answers before any timing is printed.
Re-run it before changing the storage design, and add a candidate there before adopting it.

The object-storage table's last row is not a candidate but `JSHeap` itself, driven through its public API from another module, as the interpreter will drive it.
Watch that row when changing anything on a hot path.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.

## How the DOM is expected to hold wrappers

Not built yet; this is how `Packages/DOM/AGENT.md`'s plan maps onto this design.

- A wrapper is an ordinary object whose host data is its `NodeID`.
  The DOM never holds a JavaScript value, so there is no cycle between the DOM's storage and the heap.
- Identity: Bindings keeps, per tree, a table from `NodeID` to a weak reference to the wrapper.
  A dead wrapper reads as nil, and the next access makes a new one.
- Lifetime: during a collection the heap calls Bindings' tracer for each marked object with host data.
  Bindings looks up that node's tree root, and the first time it sees a root it marks the wrappers of every node in that tree that has one (every node in a tree can reach every other through `parentNode` and `childNodes`).
  After marking, Bindings knows the set of live tree roots and hands it to `DOMTree` for its sweep.
- Expando properties on a wrapper live on the wrapper object, so they die with it; a node with expandos must therefore keep its wrapper alive, which the tracer does by marking it when its tree is alive.
  That is a policy for Bindings to decide; the heap only needs to give it the hook.

## Risks

- Forgetting to root a value across a call into scripts.
  Mitigated by safepoint-only collection (most built-ins never need to root) and the debug mode that collects at every safepoint and traps on dead rows.
  Not eliminated.
- A `JSValue` used with a heap that did not make it.
  It names some other heap's row; nothing traps.
  Bindings and the embedder must keep one heap per agent and never mix values.
- An index reused after a sweep.
  Outside the debug mode a stale value names whatever was allocated in its row next.
  That is a logic error, not memory unsafety, but it can confuse objects; the debug mode exists to find these.
- The shape tree is never collected.
  Dictionary mode bounds it for map-like objects; a page that builds many differently shaped objects grows it.
  Collecting shapes is the first collector improvement to make if memory profiles show it.
- Rows in one Swift array: growing the array copies every row (amortized), and any accidental copy of the array is a full copy.
  The heap being noncopyable and passed `inout` keeps the array uniquely referenced.
- The tracer is 25% slower than raw pages.
  If pause times matter before an incremental collector exists, raw pages behind the same API is the fallback.
