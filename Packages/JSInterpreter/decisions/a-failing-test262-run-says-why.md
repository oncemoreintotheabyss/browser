# A failing test262 run says why

`Test262Run.failure()` returns the reason (the thrown error's string, a compile error, a missing async completion), and `CONFORMANCE_VERBOSE=1 script/test built-ins/X` prints it for each failing run.
A Swift trap inside a run (an out-of-range index, say) hangs `swift test` instead of failing it; run the directory alone with `timeout` to find it.
