# The benchmark is a test suite enabled by an environment variable, not an executable

It needs `DOMSelectorTree` and the fixture reader, which live in the test target; an executable target, as `DOM` has, would need its own copy of the conformer or a library product exposing it.
The suite is skipped unless `SELECTORS_BENCHMARK` is set, so `script/test` and the merge queue never pay for it.
