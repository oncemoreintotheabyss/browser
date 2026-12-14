# One executable target, tested through `@testable import`

The parsing of options and the rendering are plain types the tests call; the `@main` type only reads input and writes output.
Rejected: a separate library target for two small types, and tests that launch the built binary, which need the build path and are slower.
