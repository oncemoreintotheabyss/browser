# Zstandard

Read the repo's root `AGENT.md` first.
This file adds what is specific to this package.

## Scope

Decoding Zstandard ([RFC 8878](https://www.rfc-editor.org/rfc/rfc8878)), for Fetch's `Content-Encoding: zstd`, with Meta's reference C library ([meta/zstd](https://github.com/meta/zstd), formerly facebook/zstd) behind a small Swift API.
Decode only: no compression, no dictionaries.

This is the only package that imports `libzstd`.
C stays out of every other package.

## Contract

- `ZstandardDecoder` (a class, not `Sendable`): `init(maximumWindowSize:)` (bytes, at least 1 KiB, rounded down to a power of two; `recommendedMaximumWindowSize`, 8 MiB, by default), `decode(_:)` a piece at a time, returning what the bytes so far decode to, and `finish()`, which throws when the data ended inside a frame.
  `ZstandardDecoder.decompress(_:maximumWindowSize:)` decodes a whole body.
  Frames that follow one another decode one after another; skippable frames decode to nothing; no bytes decode to nothing.
- `ZstandardError`: `corrupt(String)` (libzstd's description), `truncated`, `windowTooLarge`.

Consumed: the `libzstd` product of meta/zstd, pinned exactly to 1.6.0, under its BSD license (it is dual BSD or GPLv2).
It is built from the project's fork, [oncemoreintotheabyss/zstd](https://github.com/oncemoreintotheabyss/zstd), which `.github/workflows/sync-suite-forks.yml` keeps in step with upstream, new tags included, so the build does not depend on upstream keeping the repository or the tag.

## Conformance

`script/bootstrap` fetches zstd's own `tests/golden-decompression/` and `tests/golden-decompression-errors/` at the commit of the pinned release, with `script/fetch-suite`.
`GoldenDecompressionTests` decodes every frame in the first and expects every frame in the second to be rejected.
There is no expected-failure list and no conformance row: every file must pass, and the files test the library, not code of ours.

The fixtures in `Tests/Fixtures/` were made with the `zstd` command-line tool, as `ZstandardDecoderTests` describes.

## Decisions

Each decision is its own file in `decisions/`, added with `script/decision-add "Title"`: what was chosen, what was rejected, and why.
