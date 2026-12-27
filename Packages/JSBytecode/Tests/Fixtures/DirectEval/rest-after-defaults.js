// The rest array's register is taken before the first default's
// temporaries, which would otherwise overwrite it.
var probe;
function f(first = probe = 1, ...[second = eval("1")]) {}
