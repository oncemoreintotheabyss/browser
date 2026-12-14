# `MIMEType` and the image table come from `MIMESniffing`

The loader and this package each had a `MIMEType`; both now use `MIMESniffing`'s, so a type the loader extracts from `Content-Type` is the type `ImageDecoder` takes.
`Images.MIMEType` stays as a type alias so callers that name it keep compiling.
The image type pattern table, with the AVIF and HEIC rows described below, and the byte pattern matcher moved there too: the browsing-context rules for unknown types run the same table, and one user agent should sniff images one way.
`ImageSniffer` keeps its API and forwards.
The MIME type conformance data moved with the parser (its counts now cover whole serializations, not only essences).
This supersedes "`MIMEType` holds an essence, not a full record" below.
