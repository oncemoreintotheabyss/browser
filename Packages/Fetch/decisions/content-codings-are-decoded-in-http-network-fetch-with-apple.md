# Content codings are decoded in HTTP-network fetch with Apple's `Compression` framework, and `Zstandard` for `zstd`; `Accept-Encoding` offers exactly what it decodes: `gzip, deflate, br, zstd`, Chromium's value

`Compression`'s headers list LZ4, ZLIB (raw DEFLATE), LZMA, Brotli, LZFSE, and buffer-only Apple formats, but no Zstandard, so `zstd` goes to the `Zstandard` package (libzstd, issue 1349) with its 8 MB window limit. gzip's header and zlib's two-byte header are read here and the DEFLATE inside goes to `COMPRESSION_ZLIB`.
`deflate` without a zlib header is taken as raw DEFLATE, as browsers do for servers that send it.
Checksums and anything after the first gzip member are not checked, also as browsers do; `Compression` has no CRC-32.
A list with an unknown coding is passed through untouched (the standard's "not supported"); data that does not decode is a `badServerResponse` error from the body when it is read, a buffered body too, so the response is handed on as browsers do (#1410).
Decoding happens in `Fetcher`, not in `HTTPNetwork`, so every network (and the fixtures) gets it, and a future cache stores decoded bodies.
Rejected: `NSData.decompressed(using:)`, which needs the whole body and knows neither gzip's header nor zlib's.
