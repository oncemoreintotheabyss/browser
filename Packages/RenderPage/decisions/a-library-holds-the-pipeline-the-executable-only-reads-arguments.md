# A library holds the pipeline; the executable only reads arguments

Tests cannot import an executable target, and the pipeline is what needs testing.
`main.swift` reads `CommandLine.arguments`, prints usage, and reports errors; everything else is in `RenderPage`.
Rejected: Swift Argument Parser, a third-party dependency for six flags.
