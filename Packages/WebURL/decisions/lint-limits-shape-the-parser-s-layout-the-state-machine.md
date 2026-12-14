# Lint limits shape the parser's layout: the state machine is one `URLParser` struct with its states in extensions, one file per group of states, and the state dispatch is split across three functions because SwiftLint counts every `case` toward a function's complexity limit of 10

Rejected: disabling the rule inline, which would weaken a shared check.
