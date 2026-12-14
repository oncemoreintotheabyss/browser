# Lint limits shape the dispatch, and the bytecode does not care

A function body may be 50 lines, so the interpreter's switch is split: the hottest instructions in the run loop's own switch, the rest behind its `default`.
An enum of enums (one case per group) was measured at 17.1 to 20.0 ns per iteration against 14.4 for a flat enum, so the instruction set stays one flat enum.
