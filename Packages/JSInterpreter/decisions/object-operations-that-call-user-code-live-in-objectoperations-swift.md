# Object operations that call user code live in `ObjectOperations.swift`

`defineOwnProperty`, `definePropertyOrThrow`, `createDataPropertyOrThrow`, `set` (calling setters), `setOrThrow`, `deletePropertyOrThrow`, and the integrity levels turn the heap's answers into language errors; `forEachValue` iterates from Swift and closes the iterator when its body throws.
Built-ins use these rather than the heap's internal methods directly, so a Proxy later needs one place changed.
`InternalMethods.swift` has the rest (`getOwnProperty`, `ownPropertyKeys`, `hasProperty`, `delete`, the prototype and extensibility methods, and IsArray), throwing, for any object a script can hand over; objects the engine has just made itself still use the heap's.
