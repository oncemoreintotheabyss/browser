# A proxy's traps run in the runtime's internal methods

`InternalMethods.swift` sends a proxy to `Proxy*.swift`, and `get`, `set`, and `hasProperty` follow the heap's `.proxy` answers, so a proxy anywhere on a prototype chain is reached.
A proxy forwarding to a proxy recurses in Swift, so each step counts toward `maximumNestedRuns`.
The keys an `ownKeys` trap lists, the prototype a `getPrototypeOf` trap returns, and the value, getter, and setter a `getOwnPropertyDescriptor` trap reports are kept alive until the job ends (AddToKeptObjects), since atoms are weak and a caller holding them (the for-in walk, `getOwnPropertyDescriptors`) may run user code that collects.
Rejected: rooting the keys at every caller, two dozen sites each needing a scope.
