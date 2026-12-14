# Structured field parsing is written here from RFC 9651 section 4.2, with serialization (4.1) so the corpus's `canonical` forms check what was parsed

No parser existed in the repo, and Foundation has no public one.
Base64 is written here too: the RFC asks parsers to accept missing padding and non-zero pad bits, which `Data(base64Encoded:)` does not promise.
