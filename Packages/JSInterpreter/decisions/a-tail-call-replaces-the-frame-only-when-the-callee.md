# A tail call replaces the frame only when the callee would get one

`tailCall` on an ECMAScript function, from a frame that is not a [[Construct]], moves the callee, `this`, and the arguments to the frame's base and starts the callee there, keeping the frame's return register and register height, so strict recursion in tail position runs in constant frames.
From a [[Construct]] frame (whose result may still become `this`), or to a host function, bound function, or Proxy, it is an ordinary `call`, and the `return` the compiler puts after it finishes.
So a tail call through a bound function or a Proxy still uses a frame (#1196).
Rejected: recording the feature as a deliberate gap, as V8 and SpiderMonkey do: the specification requires it, and test262's 35 `tail-call-optimization` tests measure it.
