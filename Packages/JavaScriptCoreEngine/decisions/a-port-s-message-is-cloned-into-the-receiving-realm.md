# A port's message is cloned into the receiving realm when it is posted

HTML serializes a message when it is posted and deserializes it in the receiving port's realm when the task delivering it runs.
`MessagePort.postMessage()` does both at once, with the clone of the realm the receiving port is in then, as `window.postMessage()` already clones into the target window's realm.
The clone is in JavaScript (`StructuredClone.js`), with no serialized form between realms, so serializing alone would mean a second clone at delivery, with every transferred port and buffer moved twice.
The two differ only when the receiving port is transferred to another realm while messages wait in its queue: they arrive with objects of the realm they were cloned into.
For the same reason no `messageerror` is fired: a clone that would fail throws at `postMessage()`.
Port states live in a weak map every realm of the agent shares (`bindings.sharedWeakMap`), so a realm's clone tells a port of another realm from an ordinary object and can move it.
