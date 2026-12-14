# The console prints strings and accepts every method

`log`, `info`, `warn`, `error`, `debug`, and the printing methods (`dir`, `table`, `trace`, `group`) convert each argument with ToString and join them with spaces; `assert` prints "Assertion failed" when its condition is falsy.
Format specifiers (`%s`, `%o`, `%c`) are not applied, and objects print as `[object Object]`.
Methods that keep state (`count`, `time`, `groupEnd`, `clear`) exist and do nothing, so a page that calls them does not stop with a `TypeError`.
