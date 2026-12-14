# Implement the standard's parser in Swift rather than wrap Foundation

Foundation matches 44% of `urltestdata.json`, and the mismatches are not a thin layer: they are in every component and in what counts as a failure.
A wrapper would have to pre-parse the input to fix the scheme, host, path, and failure rules, which is the standard's state machine anyway, with Foundation's RFC 3986 behavior left underneath to work around.
Rejected: wrapping `URL`; wrapping `URLComponents` (same numbers, and it has no base URL support of its own).
