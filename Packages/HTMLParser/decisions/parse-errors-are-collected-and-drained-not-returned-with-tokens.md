# Parse errors are collected and drained, not returned with tokens

`takeParseErrors()` returns the errors found since the last call.
Rejected: an error token in the token stream (most consumers ignore errors and would have to filter them), and a callback (a closure in a `Sendable` struct).
