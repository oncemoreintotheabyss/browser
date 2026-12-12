function* inner() { yield 1; return 2; }
function* outer() { const last = yield* inner(); yield last; }
