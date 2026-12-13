# Zstandard

Read the repo's root `AGENT.md` first. This file adds what is specific to this package.

## Scope

Decoding Zstandard ([RFC 8878](https://www.rfc-editor.org/rfc/rfc8878)), for Fetch's `Content-Encoding: zstd`, with Meta's reference C library ([meta/zstd](https://github.com/meta/zstd), formerly facebook/zstd) behind a small Swift API. Decode only: no compression, no dictionaries.

This is the only package that imports `libzstd`. C stays out of every other package.

## Contract

- `ZstandardDecoder` (a class, not `Sendable`): `init(maximumWindowSize:)` (bytes, at least 1 KiB, rounded down to a power of two; `recommendedMaximumWindowSize`, 8 MiB, by default), `decode(_:)` a piece at a time, returning what the bytes so far decode to, and `finish()`, which throws when the data ended inside a frame. `ZstandardDecoder.decompress(_:maximumWindowSize:)` decodes a whole body. Frames that follow one another decode one after another; skippable frames decode to nothing; no bytes decode to nothing.
- `ZstandardError`: `corrupt(String)` (libzstd's description), `truncated`, `windowTooLarge`.

Consumed: the `libzstd` product of meta/zstd, pinned exactly to 1.6.0, under its BSD license (it is dual BSD or GPLv2).

## Conformance

`script/bootstrap` fetches zstd's own `tests/golden-decompression/` and `tests/golden-decompression-errors/` at the commit of the pinned release, with `script/fetch-suite`. `GoldenDecompressionTests` decodes every frame in the first and expects every frame in the second to be rejected. There is no expected-failure list and no conformance row: every file must pass, and the files test the library, not code of ours.

The fixtures in `Tests/Fixtures/` were made with the `zstd` command-line tool, as `ZstandardDecoderTests` describes.

## Decisions

Newest first. What was chosen, what was rejected, and why.

- **The reference C library, wrapped here** (issue 1349, the repo's first third-party dependency and first C). Apple's Compression framework has no zstd in the macOS 27 SDK. Meta's repository ships its own `Package.swift` with one C target and no dependencies, so it is taken as is, pinned with `exact:`. Rejected: writing a decoder in Swift first (a large format with entropy coding to get right before Fetch could decode anything; a Swift decoder may replace this later, issue 1350, with this one as its oracle), and third-party Swift binding packages (another maintainer between us and the reference code, for a wrapper this small). Known cost: the target compiles the compressor and dictionary builder too, on every build that includes this package.
- **The window limit is the caller's, 8 MiB by default.** RFC 8878 recommends that decoders support windows of at least 8 MB, and the `zstd` content coding caps them there; a frame asking for more is `windowTooLarge`, not a reason to allocate.
- **`decode(_:)` stops calling the library once the input is used up and the frame has ended**, even when the last chunk of output was full: another call with no input would begin reading a next frame's header, and `finish()` would then call the data truncated (zstd's `rle-first-block.zst` golden file, whose 1 MiB output ends on a chunk boundary).
