# test262's code-point sweeps of RegExp run only when named

`CharacterClassEscapes` and `property-escapes/generated` take minutes through a debug interpreter, so `script/test` skips them unless a selection names them.
Most of their time is the harness's `buildString`, which appends every code point to an array one element at a time.
The rest of `property-escapes`, syntax errors and two small tests, takes seconds and runs with everything else.
JSRegExp checks the generated property escape tests in release mode.
