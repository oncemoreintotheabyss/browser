# A proxy is an object kind whose walks stop

A proxy is a row of kind `proxy` or `callableProxy`, with its target and handler in a side table, and every walk up a prototype chain here ([[Get]], [[Set]], [[HasProperty]], and the cycle check of [[SetPrototypeOf]]) checks each object for it and hands the proxy back.
A callable proxy's [[Call]] is a host function's slots the interpreter passes in, so calls, `typeof`, and IsConstructor need nothing new.
Rejected: a proxy as an ordinary object with internal slots the interpreter recognizes, since the heap's walks would then pass through a proxy on a prototype chain as if it were an empty object; and a precondition failure in a proxy's own internal methods here, since a call site that missed the interpreter's dispatch would then crash rather than see an empty object.
