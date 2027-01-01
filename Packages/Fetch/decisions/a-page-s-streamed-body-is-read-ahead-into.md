# A page's streamed body is read ahead into a buffer of up to 1 MB

(#1911.)
`Fetcher`'s body stream reads the connection only when it is read, and an HTTP/1.1 connection is busy until its body ends, so a page that never reads its responses' bodies (`abort/general.any.js` fetches `data.json` many times and reads few) used up its six connections and hung.
`PageResponseBody` reads ahead of the page, as a browser's network layer reads into a buffer, and stops reading while 1 MB waits unread; a body that has all come frees its connection whether the page reads it or not.
It reads off the main actor, from as soon as `Fetcher` answers (`ResponseReadAhead`, #2476): a synchronous `XMLHttpRequest` blocks the main thread, and while bodies were read there, six of them held their connections until a synchronous request waiting for one gave up.
Rejected: reading on the main actor, which a blocked main thread stops.
Rejected: reading only as the page pulls, which hangs such pages, and reading every body whole, which cannot answer a body that never ends.
