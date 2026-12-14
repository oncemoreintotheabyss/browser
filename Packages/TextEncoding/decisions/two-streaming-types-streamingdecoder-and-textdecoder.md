# Two streaming types: `StreamingDecoder` and `TextDecoder`

The standard has two different byte order mark behaviours: the `decode` hook (a mark overrides the encoding) and the `TextDecoder` API (a mark matching the decoder's own encoding is stripped unless `ignoreBOM`).
`StreamingDecoder` does neither and is the building block; `TextDecoder` adds the API behaviour; a loader that needs a streaming `decode` hook calls `Encoding.sniffBOM` on the first bytes and then uses a `StreamingDecoder`.
Rejected: one type with flags for every combination.
