# Responses are sniffed as in a browsing context

(MIME Sniffing section 8.1, the MIME type sniffing algorithm), with the supplied type extracted from `Content-Type` and the apache bug flag on its last value.
`response(for:)` (and so `load`) runs the unknown-type rules when the server or the file's extension gave no usable type and puts the computed type in `contentType`, so a file or response with no type is HTML only when its bytes look like HTML, and a sniffed `text/plain` is refused like a labeled one.
`document(from:)` and `decode` sniff past a supplied type as the algorithm says (an old Apache `text/plain` is never HTML), but take a response with no `Content-Type` at all as `text/html`: such a response was built by a caller from bytes it knows are HTML (standard input, RenderPage's sample files), since `response(for:)` always fills it in.
Rejected: sniffing those too, which would refuse any such page that starts with text or a `<section>`.
This supersedes "A response without a parsable `Content-Type` is HTML" below.
`utf-16le-bom.html` got a `.headers` file, since a byte order mark alone sniffs as `text/plain`.
