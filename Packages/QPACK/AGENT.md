# QPACK

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

[RFC 9204](https://www.rfc-editor.org/rfc/rfc9204), QPACK: Field Compression for HTTP/3. A decoder with the dynamic table the peer's encoder builds on its encoder stream, blocked field sections, and the decoder-stream instructions to send back; an encoder that uses the static table and literals only. It knows nothing of QUIC streams or HTTP/3 frames; `Fetch`'s HTTP/3 client (issue 327) carries the bytes.

Not here: an encoder that uses the dynamic table (and so an encoder stream), and checking that fields are valid HTTP/3 fields, which is the HTTP/3 layer's.

## Contract

Exposed, all `Sendable` values. Fields are `HPACK.HPACKHeaderField` (octets, and `isSensitive` for the never-indexed bit).

- `QPACKDecoder`: `init(maximumTableCapacity:maximumBlockedStreams:)` (the SETTINGS_QPACK_MAX_TABLE_CAPACITY and SETTINGS_QPACK_BLOCKED_STREAMS this end sent), `insertCount`, `mutating decode(_ block:streamID:) throws(QPACKError) -> [HPACKHeaderField]?` (nil while blocked), `mutating receiveEncoderStream(_:) throws(QPACKError) -> [QPACKDecodedSection]` (bytes as they arrive, split anywhere; returns the sections they unblock), `mutating takeDecoderStreamInstructions() -> [UInt8]`, `mutating cancel(streamID:)`.
- `QPACKDecodedSection` (`streamID`, `fields`).
- `QPACKEncoder`: `init()`, `encode(_ fields:) -> [UInt8]`.
- `QPACKError`: `decompressionFailed(String)`, `encoderStreamError(String)`, and `code`, the HTTP/3 error code.

Consumed: `HPACK` (`HPACKHeaderField`, `HPACKInteger`, `HPACKHuffman`: QPACK's integers and Huffman code are HPACK's).

## Conformance

Run `script/bootstrap` once, then `script/test` (in release: see Decisions).

- [qpackers/qifs](https://github.com/qpackers/qifs) at `da52cd936b3e34dac7ac12aa8066fc57676af106` (MIT), the head of `master`: every file six encoders (f5, ls-qpack, nghttp3, proxygen, qthingey, quinn) wrote for the QPACK-06 offline interop, decoded with the table capacity and blocked-stream limit its name gives, each stream's header list compared with its QIF's. Reported as ["qifs"](https://oncemoreintotheabyss.github.io/browser/spec/networking/qifs/) under "Networking", one result per encoder. The interop starts with the table at its full capacity without an instruction saying so, so the harness sends one first. `examples` is left out: its QIF does not hold what its streams encode.
- Every QIF header list encoded by this encoder and decoded back.
- `QPACKDecoderStreamTests`: acknowledgments, insert count increments, blocking, cancellation, and the limits.

The ratchet is ConformanceRunner's, with `InteropFiles` as the adapter: `Tests/ExpectedFailures/qifs/encoded/qpack-06/<folder>.txt`, one failing file per line (none now). `CONFORMANCE_RATCHET=tighten script/test` drops files that pass from the lists; check the diff.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **The encoder never uses the dynamic table.** A client sends few, small header lists per connection, and without the table nothing it sends can block the server, it needs no encoder stream, and it never has to track acknowledgments. The decoder does keep one, since servers compress with it when allowed. Rejected for now: a dynamic-table encoder; measure first.
- **Tests run in release** (`script/test`): qifs is about 200,000 field sections, most of a minute in a debug build and two seconds in release, as `JSRegExp` does for test262.
- **Fields are HPACK's `HPACKHeaderField`, and the integers and Huffman code HPACK's**, which RFC 9204 reuses by reference; the static table is QPACK's own, generated from RFC 9204's Appendix A (`QPACKStaticTable+Entries.swift`, joining the values the RFC's table wraps). Rejected: copying HPACK's primitives here.
- **Package name `QPACK`**, the RFC's.
