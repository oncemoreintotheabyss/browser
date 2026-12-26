# A host-defined global is the realm's global object with a prototype the host sets

InitializeHostDefinedRealm lets a host supply the global object and the global `this`; a Window is an ordinary object whose prototype chain (Window.prototype, EventTarget.prototype) is made from the realm's intrinsics.
So the runtime keeps making the global object itself, and the host gives it a prototype with `setGlobalPrototype(_:realm:)` and host data through the heap once the realm exists.
`setGlobalThisValue(_:realm:)` sets [[GlobalThisValue]] (a WindowProxy), which a Script's `this`, a sloppy function's missing `this`, and `globalThis` use.
Rejected: a callback that makes the global between CreateRealm and SetDefaultGlobalBindings, as the specification orders them, since every installer makes its intrinsics and its global bindings in one step and would have to be split.
Rejected: swapping in a host-made object after the bindings are installed, which would mean copying every binding and finding every place that kept the old global.
An immutable prototype for the global, as Web IDL gives global platform objects, waits on the immutable prototype exotic object of #3075.
