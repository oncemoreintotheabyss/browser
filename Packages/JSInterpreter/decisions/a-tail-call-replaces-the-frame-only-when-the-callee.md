# A tail call replaces the frame only when the callee would get one

`tailCall` on an ECMAScript function, from a frame that is not a [[Construct]], moves the callee, `this`, and the arguments to the frame's base and starts the callee there, keeping the frame's return register and register height, so strict recursion in tail position runs in constant frames.
A bound function or a Proxy is followed first (`tailCallee(_:)`): a bound function to its target with its bound `this` and arguments, a Proxy to its `apply` trap or, with none, its target, so the function behind them takes the frame (#1196).
The proxy is checked and its trap got before the frame goes, so a revoked proxy's TypeError is the calling function's realm's, as test262's `tco-fn-realm.js` expects.
From a [[Construct]] frame (whose result may still become `this`), or to a host function, it is an ordinary call, and the `return` the compiler puts after it finishes.
Rejected: recording the feature as a deliberate gap, as V8 and SpiderMonkey do: the specification requires it, and test262's 35 `tail-call-optimization` tests measure it.
