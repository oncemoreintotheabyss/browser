# Encoding detection goes through TextEncoding

XMLSyntax finds a document's encoding from its byte order mark and its XML declaration, as XML 1.0's appendix F describes, and decodes with the TextEncoding package.
A declared encoding that contradicts the bytes (a UTF-16 byte order mark with `encoding="ISO-8859-1"`, say) is a fatal error, and so is an encoding TextEncoding does not know.
Rejected: iconv and Foundation's string encodings, which would add a second implementation of the Encoding Standard beside TextEncoding.
