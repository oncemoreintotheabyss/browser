# The fetch() classes' companions are plain JavaScript

`Blob`, `File`, `FormData`, `URLSearchParams`, `ReadableStream`, `AbortSignal`, `TextEncoder`, the multipart/form-data codec, and MIME type parsing for `blob()` and `formData()` are binding scripts with no natives (#1451).
They work on strings and bytes the realm already has.
Rejected: reaching WebURL, FormEncoding, and MIMESniffing through new `DocumentHost` seams, as #975 planned for `URLSearchParams`: a contract change per interface, for algorithms of a few dozen lines.
The cost is a second copy of the urlencoded parser and the MIME type parser, checked by the same web-platform-tests through Fetch's harness ratchet.
Rules that belong to a package with state or policy (header validity, URL parsing) still come through seams.
