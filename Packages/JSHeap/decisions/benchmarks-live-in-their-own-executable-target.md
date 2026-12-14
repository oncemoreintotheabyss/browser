# Benchmarks live in their own executable target

As in `Packages/DOM/`: `JSHeapBenchmark` is an executable target that the package's tests do not run, and `script/benchmark` runs it in release mode.
The prototypes live there, self-contained, so they can be compared with the real heap later without the library depending on them.
