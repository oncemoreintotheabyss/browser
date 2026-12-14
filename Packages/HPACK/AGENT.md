# HPACK

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

[RFC 7541](https://www.rfc-editor.org/rfc/rfc7541), HPACK: Header Compression for HTTP/2.
Encoding and decoding header blocks, with the static table, a dynamic table per direction, integers, string literals, and the Huffman code.
It knows nothing of HTTP/2 frames, streams, or settings; `Fetch`'s HTTP/2 client uses it (issue 323).

Not here: QPACK (HTTP/3's header compression, RFC 9204), and checking that fields are valid HTTP/2 fields (lowercase names, no connection-specific fields): that is the HTTP/2 layer's.

## Contract

Exposed, all `Sendable` values:

- `HPACKHeaderField`: `name` and `value` as octets (`[UInt8]`), `isSensitive` (sent never indexed, section 7.1.3), `init(name:value:isSensitive:)` from octets or from strings (their UTF-8), `tableSize` (section 4.1).
- `HPACKDecoder`: `init(maximumTableSize:maximumHeaderListSize:)`, `maximumTableSizeLimit` (the SETTINGS_HEADER_TABLE_SIZE this end sent), `maximumHeaderListSize` (SETTINGS_MAX_HEADER_LIST_SIZE), `tableSize`, `mutating decode(_ block:) throws(HPACKError) -> [HPACKHeaderField]`.
  A decoded never-indexed field comes back with `isSensitive` set.
- `HPACKEncoder`: `init(maximumTableSize:)`, `maximumTableSize`, `setMaximumTableSize(_:)` (at most the peer's SETTINGS_HEADER_TABLE_SIZE; the next block signals it), `mutating encode(_ fields:) -> [UInt8]`.
- `HPACKInteger` (`encode(_:prefixBits:flags:into:)`, `decode(_:at:prefixBits:)`, `maximum`) and `HPACKHuffman` (`encodedLength(of:)`, `encode(_:into:)`, `decode(_:)`): the primitives, public for QPACK, which shares them.
- `HPACKError`: `truncated`, `integerOverflow`, `invalidIndex(Int)`, `invalidHuffmanCode`, `tableSizeUpdateTooLarge(Int)`, `tableSizeUpdateNotAtStart`, `headerListTooLarge`.
  Every one is an HTTP/2 COMPRESSION_ERROR.

Consumed: nothing but the standard library.

## Conformance

Run `script/bootstrap` once, then `script/test`.

- [http2jp/hpack-test-case](https://github.com/http2jp/hpack-test-case) at `8a1406e7d14bfcb6c046021f13cc15cfb162726d` (MIT), the head of `master`, read as data: every story in each encoder's folder decoded in order by one decoder, each block compared with its header list.
  Reported as ["hpack-test-case"](https://oncemoreintotheabyss.github.io/browser/spec/networking/hpack-test-case/) under "Networking", one result per folder.
  `raw-data`'s header lists are encoded by this encoder and decoded back, with a 4,096 and a 256-octet table.
- RFC 7541 Appendix C.3 to C.6 (`Tests/Fixtures/rfc7541-appendix-c.json`, extracted from the RFC's text in hpack-test-case's format): decoded, and the Huffman sections (C.4, C.6) encoded byte for byte as the RFC does.
- `HPACKDecoderErrorTests`: the blocks a decoder must refuse.

The ratchet is ConformanceRunner's, with `StoryBlocks` as the adapter: `Tests/ExpectedFailures/hpack-test-case/<folder>.txt`, one failing block per line (none now).
`CONFORMANCE_RATCHET=tighten script/test` drops blocks that pass from the lists; check the diff.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
