# A parser identifier the map does not know traps

It can only happen if `HTMLTreeBuilder` breaks its contract, which its own tests check.
A DOM insertion the parser asked for that the DOM refuses is dropped, as the standard says for a failed insertion, and stops a debug build, because without scripts it means a bug in this package or the tree builder.
