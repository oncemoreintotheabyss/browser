# A callable proxy's [[Call]] and [[Construct]] are one host function, run in the caller's realm

JSHeap gives a proxy of a callable target the slots of the `proxyCall` closure, so calls, `new`, `typeof`, and IsConstructor work unchanged; the function tells [[Construct]] from [[Call]] by its new target, and resets its `builtinCalls` entry to the caller's realm, since a proxy is not a built-in function and its errors and arguments array belong to whoever called it.
Rejected: a proxy case in every call path of the run loop and of `callFunction` and `constructFunction`.
