# Weakness is the heap's ephemerons

A WeakMap's or WeakSet's entries, and a WeakRef's target, are `ephemerons` keyed by the object or unregistered symbol itself.
A WeakRef's target is also kept by a persistent root until the job ends (AddToKeptObjects); `run` calls `clearKeptObjects()` when a Script finishes.
