# Roots: collection only at safepoints; a root stack for what crosses one

Chosen: allocation never collects.
The collector runs only when its owner calls for it at a safepoint, which the interpreter places where every live value is in its register file: loop back-edges, calls, and returns.
So a built-in that allocates and calls no script cannot have a value freed under it, and needs no rooting at all.
This is a built-in that allocates twice:

```swift
func makePair(_ heap: inout JSHeap, prototype: JSObject) throws(ObjectOperationError) -> JSObject {
  let pair = heap.makeObject(prototype: prototype)
  let name = heap.makeString("pair")  // cannot collect, so `pair` is safe
  try heap.createDataProperty(pair, heap.propertyKey("name"), .string(name))
  return pair
}
```

A built-in that holds a value across a call into scripts (`Array.prototype.map` holding its result while it calls the callback) reaches a safepoint inside that call, so it must put the value on the heap's root stack first.
The root stack is one array that is both the interpreter's register file and the handle stack: a frame is a window of it, and a scope pushes and pops above the current frame.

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

The embedder's long-lived references are persistent roots (an entry in a table with a free list, released explicitly) and weak references (cleared when their target dies).
Objects may carry host data, and the embedder may pass a tracer that is called for every marked object that has some, so Bindings can mark what a wrapper keeps alive (see "How the DOM is expected to hold wrappers").

A debug mode collects at every safepoint and never reuses a swept row, and every access to a dead row traps.
That turns a value missing from the roots into a deterministic crash in tests instead of a wrong answer.

| Mechanism | Per call, collections included | Results intact |
|---|---:|---:|
| no rooting, collects inside allocation (wrong) | 35.5 | 1022 of 1024 |
| collect only at safepoints | 35.5 | 1024 of 1024 |
| handle scope | 40.3 | 1024 of 1024 |
| scratch register in the register file | 37.1 | 1024 of 1024 |
| pinned handle | 40.4 | 1024 of 1024 |

The cost of any mechanism is small (up to 14% on a call that does almost nothing else); the deciding difference is how many places must remember to use it.
The first row shows what happens when one forgets: two of the last 1,024 results were freed while still in use.
With collection at safepoints, the only code that must root anything is code that calls into scripts, which is visible at the call site and rarer than code that allocates.

Rejected: handle scopes or pinned handles around every allocation (V8's model).
Every built-in pays the discipline, and forgetting one is a silent bug that only a stress mode finds.
Rejected: a separate shadow stack.
It is the root stack under another name.
Rejected: scanning the native stack conservatively.
Swift gives no portable access to it and the optimizer may keep values only in registers.

The cost of this choice: a built-in that allocates a great deal without calling scripts cannot free garbage until it returns.
Such built-ins (`JSON.parse`, `Array.prototype.join`) mostly allocate what they return, which is live anyway.
