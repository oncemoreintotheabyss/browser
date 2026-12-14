# Built-in loops count toward the step limit

`countStep()` is called once per iteration of a built-in's loop over an array-like (`join`, `map`, `push`, CreateListFromArrayLike), so `Array.prototype.join.call({ length: 1e15 })` stops like a script's own loop.
It is not a safepoint: a built-in may hold unrooted values.
