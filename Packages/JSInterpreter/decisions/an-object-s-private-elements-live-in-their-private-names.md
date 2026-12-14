# An object's private elements live in their Private Names, not in the object

A Private Name is an object no script can reach, with internal slots of kind `privateName`; the objects that have its element are its ephemerons, each with a field's value (or a brand for a method or accessor, which the name itself holds).
So private elements are never among an object's properties (`Object.freeze`, `Reflect.ownKeys`, and later Proxy never see them) and die with the object or the class.
Rejected: private symbols as property keys in the heap, which would need JSHeap's own-keys, freezing, and lookups to skip them.
Adding a private element to a non-extensible object throws, as the stage 3 proposal nonextensible-applies-to-private asks, which test262 tests.
