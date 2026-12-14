# The supplied type of an HTTP resource is Fetch's "extract a MIME type"

, not section 5.1's bare last `Content-Type` value.
Fetch and HTML hand sniffing the extracted type, and the two agree for a single header; with several, extraction is what browsers do.
The apache bug flag is still checked on the last value, byte for byte, as 5.1 says.
