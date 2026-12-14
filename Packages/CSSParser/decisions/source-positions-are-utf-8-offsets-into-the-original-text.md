# Source positions are UTF-8 offsets into the original text

UTF-8 is `String`'s native storage, so slicing the source by a token's range is cheap, and line and column can be derived from an offset when someone needs them.
Rejected: UTF-16 offsets (what the corpus uses; the test harness converts), `String.Index` (not plain data, and tied to one string instance), and line and column pairs on every token (cost on the hot path for something only error reporting wants).
