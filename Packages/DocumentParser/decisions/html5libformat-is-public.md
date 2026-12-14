# `html5libFormat` is public

Both the conformance tests and the `HeadlessShell` tool print trees in that format, and it is the format other engines' parser tests use.
It walks with an explicit stack, so deep markup cannot overflow the call stack.
