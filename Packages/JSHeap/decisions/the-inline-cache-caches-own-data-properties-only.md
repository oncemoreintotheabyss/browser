# The inline cache caches own data properties only

`cacheableProperty` answers only for an own data property of an object in shape mode, and the cache's validity is one comparison of shape numbers, because a shape fixes every own named property's slot and attributes and shapes are never reused.
A property found on a prototype is not cacheable yet: validating it needs the receiver's shape, the prototype's identity, and the prototype's shape (the prototype link is in the row, not the shape).
Add a `cacheableInheritedProperty` with that three-part check when method calls show up in profiles.
