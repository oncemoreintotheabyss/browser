# The reference C library, wrapped here

(issue 1349, the repo's first third-party dependency and first C).
Apple's Compression framework has no zstd in the macOS 27 SDK.
Meta's repository ships its own `Package.swift` with one C target and no dependencies, so it is taken as is, pinned with `exact:`.
Rejected: writing a decoder in Swift first (a large format with entropy coding to get right before Fetch could decode anything; a Swift decoder may replace this later, issue 1350, with this one as its oracle), and third-party Swift binding packages (another maintainer between us and the reference code, for a wrapper this small).
Known cost: the target compiles the compressor and dictionary builder too, on every build that includes this package.
