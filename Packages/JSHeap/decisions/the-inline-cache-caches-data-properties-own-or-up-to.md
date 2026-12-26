# The inline cache caches data properties own or up to two prototypes up

`cacheableProperty` answers only for an own data property, and for an object in shape mode the cache's validity is one comparison of shape numbers, because a shape fixes every own named property's slot and attributes and shapes are never reused.
For an object in dictionary mode, the cache names the key's position in the object's dictionary, which stays the same until the dictionary compacts, and a hit compares the key kept there and reads its attributes.
That matters for the global object, which has more than `ShapeTree.maximumProperties` properties and so is always in dictionary mode: without it no global binding was cached, and `fib(33)` spent over a third of its time looking `fib` up.
Rejected for dictionary mode: a version number per dictionary bumped on every change, since a key-and-position check needs no bookkeeping on writes and survives adding other properties.

`cacheableInheritedProperty` answers for a data property of the receiver's prototype or of that prototype's prototype: `array.push`, a class's method, and a subclass instance's inherited method.
A hit checks the receiver's shape and kind (the kind for exotic own keys a shape does not hold, such as an array's `length`), each prototype link by identity, the shape of the prototype between, and then the holder's own entry as for any own property.
The receiver and the prototype between must be in shape mode, since only a shape vouches that the key stays absent.
Identities are compared from the receiver outwards, so an entry never reads an object no live receiver links to, and needs no tracing.
Deeper chains are not cached: each link costs two comparisons and a wider entry, and the common cases are one or two links.
Rejected: a heap-wide epoch bumped whenever an object used as a prototype changes, as V8's validity cells do per prototype, which would cache any depth with one check; every mutation path would have to bump it, and one missed path is a silent wrong answer.
`cacheableInheritedAccessor` answers for an accessor found the same way (DOM attributes, which Web IDL puts on interface prototypes, and `Map.prototype.size`), and `cachedGetter` hands back the getter for the interpreter to call, since the heap never runs user code.
The entry says it is an accessor, so `cachedValue` misses on it and `cachedGetter` on a data property's, and an accessor that becomes a data property (or the reverse) misses too: in shape mode its attributes change the holder's shape, and in dictionary mode a hit checks the kind.
Rejected: one read that answers a value or a getter, like `get`'s `GetResult`, since every data hit, the common case, would then pay for building and taking apart the result.
Own accessors are not cached: an object literal's getter is rarer on hot paths than a prototype's.
