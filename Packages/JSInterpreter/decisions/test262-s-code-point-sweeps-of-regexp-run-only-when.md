# test262's code-point sweeps of RegExp run only when named

`property-escapes/generated` takes minutes through a debug interpreter, so `script/test` skips it unless a selection names it.
Most of its time is the harness's `buildString`, which appends every code point to an array one element at a time.
The rest of `property-escapes`, syntax errors and two small tests, takes seconds and runs with everything else.
JSRegExp checks the generated property escape tests in release mode.
`CharacterClassEscapes` was skipped the same way until appending to an array and shrinking one got fast paths in JSHeap (#3616, #3653); its 24 runs now take about a minute and a half on one thread of a busy machine, spread over the run's threads, so it runs and counts with the rest of `built-ins` (#3617).
