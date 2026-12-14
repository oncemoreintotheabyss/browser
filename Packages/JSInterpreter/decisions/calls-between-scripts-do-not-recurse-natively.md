# Calls between scripts do not recurse natively

A `call` or `construct` instruction on an ECMAScript function pushes a frame in the same run loop, whose window starts at the caller's callee register (so arguments are not copied), and `return` pops it.
Only calls from Swift (getters, setters, `valueOf`, callbacks of built-ins, the embedder) start a nested run loop, bounded by `maximumNestedRuns`.
So `maximumCallDepth` frames of recursion need no native stack, and an exception unwinds frames in a loop, looking up each frame's handler table, stopping at the frame a run loop started with.
