# Encoding detection goes through TextEncoding

XMLSyntax finds a document's encoding from its byte order mark and its XML declaration, as XML 1.0's appendix F describes, and decodes with the TextEncoding package.
A declared encoding that contradicts the bytes (a UTF-16 byte order mark with `encoding="ISO-8859-1"`, say) is a fatal error, and so is an encoding TextEncoding does not know.
Labels mean what the Encoding Standard says, as in browsers: `ISO-8859-1` and `US-ASCII` decode as windows-1252, and a label that maps to the replacement encoding counts as unknown.
`UTF-16` declared with either UTF-16 byte order mark is not a contradiction, though its label names little-endian.
UTF-16 without a byte order mark is accepted when the document starts with `<?` in UTF-16, as appendix F allows, though section 4.3.3 says UTF-16 must start with one.
An encoding from the transport (a response's `charset`) overrides the declaration but not a byte order mark, as RFC 7303 section 3.2 says and browsers do; with one, a declaration that disagrees is not an error.
UCS-4 and EBCDIC are not detected: TextEncoding does not know them, so such a document fails as UTF-8.
Rejected: iconv and Foundation's string encodings, which would add a second implementation of the Encoding Standard beside TextEncoding.
