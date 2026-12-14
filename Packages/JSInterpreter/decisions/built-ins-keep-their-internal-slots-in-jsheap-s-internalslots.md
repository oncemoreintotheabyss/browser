# Built-ins keep their internal slots in JSHeap's `InternalSlots`

`InternalSlotKind` numbers the kinds ([[BooleanData]], [[ErrorData]], a String Iterator's state, and the rest as they come), and `makeObject(prototype:slots:values:)`, `hasSlots`, and `slotValue` read and make them.
ToObject makes real wrappers, and the engine's own errors have [[ErrorData]], so `Object.prototype.toString` and `Error.isError` see them.
Rejected: hidden symbol-keyed properties, which `Reflect.ownKeys` would show; generators and class fields used them once and moved over too.
