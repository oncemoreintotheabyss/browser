# The inline cache for adding a property checks the whole prototype chain

A write that adds a property (`this.x = x` in a constructor) is only an addition if no prototype has the key: a setter would run instead, and a read-only property would refuse the write.
`CachedAddition` therefore records the whole chain, each prototype's identity and shape and null after the last, and a hit compares them all, along with the receiver's shape, kind, and extensibility.
Chains longer than three prototypes are not cached: a class instance's chain is two (its class's prototype, then Object.prototype), a subclass instance's three, and an object literal's one.
Every prototype must be in shape mode, since only a shape vouches that the key stays absent.
Rejected: checking only the receiver's shape and walking the chain on each hit, which keeps the own-property lookups on every prototype (a hashed one on Object.prototype) that the cache exists to skip.
Rejected, as for the inherited-property cache: a validity cell per prototype or a heap-wide epoch, which every mutation path would have to invalidate.
Rejected: caching an addition when a prototype has the key as a writable data property, which [[Set]] also turns into an own property; it is rare, and the cached chain would then have to vouch for that property's attributes too.
