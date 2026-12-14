# `TestScriptEvaluator` learns host properties, not JavaScript

Issue 1002 lists 58 `css/selectors` files that check matching through computed style.
Only the `:lang()` files use forms the reader already parses; the rest need arrow functions, `let`, wrapper functions, named-element globals, `querySelector`, or `getPropertyValue`.
The reader gained `offsetWidth` and nothing else.
Rejected: copying `Selectors`' test-only `PageScriptInterpreter`, or growing this reader into one.
The owner since chose JavaScriptCore for JavaScript in tests (issue 1134): the other files run through `WPTTestharness` (`SelectorsPageTests`), and this reader stays only until the `old-tests` and `:lang()` files move there too.
