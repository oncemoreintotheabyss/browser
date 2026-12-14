# Blocks and functions nest at most 128 deep

The parser is recursive, and CSS from the network must not be able to overflow the stack.
Past the limit the contents of the block or function are skipped without recursion, it comes out empty, and a `nestingTooDeep` parse error is recorded.
Rejected: an explicit stack throughout, which makes every algorithm harder to compare with the specification for input nobody writes.
