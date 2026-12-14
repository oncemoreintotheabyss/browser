# test262's code-point sweeps of RegExp run only when named

`CharacterClassEscapes` and `property-escapes` take minutes through a debug interpreter, so `script/test` skips them unless a selection names them; their runs leave the totals, which drop by 1,250 runs and lose no pass.
JSRegExp checks the generated property escape tests in release mode.
