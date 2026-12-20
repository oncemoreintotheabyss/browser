# The fetch() classes' companions are plain JavaScript

`Blob`, `File`, `FormData`, `URLSearchParams`, `ReadableStream`, `AbortSignal`, and `TextEncoder` are binding scripts (#1451).
They keep their state in JavaScript, on strings and bytes the realm already has.
An algorithm that a package of this repo owns is not copied into them: it comes through a `DocumentHost` seam, however small it is and however much slower the crossing (#1521).
The urlencoded parser and serializer and the multipart/form-data encoding are FormEncoding's (`FormEntryEncoding`), "extract a MIME type" is MIMESniffing's (`MIMETypeParsing`), UTF-8 encode and decode are TextEncoding's (`TextEncodings`), as header validity is Fetch's and URL parsing WebURL's.
A page without the seam gets a `TypeError` where UTF-8 is needed, not a fallback copy (#1560).
Rejected: the bindings' own JavaScript copies of those algorithms, which #1451 first chose as cheaper than a contract change per interface; two implementations of one spec drift wherever the tests have gaps.
The multipart/form-data parser stays in `Multipart.js` because no package has one (#1555).
