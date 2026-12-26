# The inline cache caches own data properties only

`cacheableProperty` answers only for an own data property, and for an object in shape mode the cache's validity is one comparison of shape numbers, because a shape fixes every own named property's slot and attributes and shapes are never reused.
For an object in dictionary mode, the cache names the key's position in the object's dictionary, which stays the same until the dictionary compacts, and a hit compares the key kept there and reads its attributes.
That matters for the global object, which has more than `ShapeTree.maximumProperties` properties and so is always in dictionary mode: without it no global binding was cached, and `fib(33)` spent over a third of its time looking `fib` up.
Rejected for dictionary mode: a version number per dictionary bumped on every change, since a key-and-position check needs no bookkeeping on writes and survives adding other properties.
A property found on a prototype is not cacheable yet: validating it needs the receiver's shape, the prototype's identity, and the prototype's shape (the prototype link is in the row, not the shape).
Add a `cacheableInheritedProperty` with that three-part check when method calls show up in profiles.
