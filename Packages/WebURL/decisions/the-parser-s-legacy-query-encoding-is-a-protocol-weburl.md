# The parser's legacy query encoding is a protocol, `WebURL.QueryEncoding`, not a dependency on TextEncoding, so the library still consumes no package; whoever holds the document's encoding (HTML, the loader) supplies the conformer

Its method takes the whole query and returns every run at once, because "percent-encode after encoding" needs one encoder for the whole query (ISO-2022-JP's has state).
Rejected: a parameter of type `TextEncoding.Encoding`, which would make every consumer of WebURL build TextEncoding.
The setters never pass an encoding, as the `URL` interface is always UTF-8.
