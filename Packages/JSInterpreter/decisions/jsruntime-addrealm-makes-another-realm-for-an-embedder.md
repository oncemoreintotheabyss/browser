# `JSRuntime.addRealm()` makes another realm for an embedder

test262's `$262.createRealm` uses it, so the cross-realm tests (`proto-from-ctor-realm` and the rest) run.
GetFunctionRealm (`functionRealm(of:)`) reads a function's [[Realm]] from its callable slots and follows bound functions and proxies.
ArraySpeciesCreate compares a constructor with its realm's `.arrayConstructor` intrinsic.
Rejected: matching every realm's `Array.prototype.constructor`, which a script can overwrite.
