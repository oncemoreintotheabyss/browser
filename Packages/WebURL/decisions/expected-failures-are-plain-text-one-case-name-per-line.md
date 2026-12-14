# Expected failures are plain text, one case name per line, in `Tests/ExpectedFailures/wpt/<path of the upstream file>.txt`

A case is named by its input (and base), with everything outside printable ASCII escaped, so a name survives upstream reordering.
Rejected: case indexes, which shift when the pinned commit moves.
`CONFORMANCE_RATCHET=record script/test` rewrites the lists.
