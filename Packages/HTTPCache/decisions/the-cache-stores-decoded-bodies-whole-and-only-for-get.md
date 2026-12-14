# The cache stores decoded bodies, whole, and only for `GET`

(and a `POST` that names its own URL, above).
Fetch decodes content codings before the cache sees a response, so the stored body is what a reader reads; `Content-Encoding` stays in the stored header fields, as Fetch keeps it in every response.
A streamed body is stored as it is read (`StoringBodyReader`), once it ends, and before its reader sees the end, so the next request finds it; one larger than `maximumBodySize` (16 MiB), or dropped or failed partway, is not stored.
Rejected: reading the body to the end before handing the response on, which would undo streaming.
