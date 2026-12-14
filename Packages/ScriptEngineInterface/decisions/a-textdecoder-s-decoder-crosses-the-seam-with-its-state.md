# A `TextDecoder`'s decoder crosses the seam with its state

`TextEncodings.makeDecoder(label:fatal:ignoreBOM:)` gives the engine a `TextDecoding` value that keeps its own state between streaming `decode()` calls, and the engine keeps it with its `TextDecoder` object.
Unlike `FetchHeaderRules`, the questions cannot be stateless: a legacy decoder's state (ISO-2022-JP's mode, a lead byte, bytes to restore) is the encoding implementation's, and only it can carry that between chunks.
Rejected: the engine keeping the undecoded tail of a stream and handing it back each call, which works for UTF-8 but would need every encoding's state machine on the engine's side.
