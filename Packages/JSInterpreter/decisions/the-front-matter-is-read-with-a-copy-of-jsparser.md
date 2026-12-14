# The front matter is read with a copy of JSParser's YAML subset parser

A test target cannot depend on another package's test target, and moving the parser into a library for two test targets is a shared change for later.
`Test262Metadata` here also reads `includes`.
