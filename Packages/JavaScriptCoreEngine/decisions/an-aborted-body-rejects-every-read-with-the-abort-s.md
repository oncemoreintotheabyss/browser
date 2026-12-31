# An aborted body rejects every read with the abort's reason

(#3872, #2233).
A fetched response whose request was aborted rejects `text()` and the like with the abort's reason each time, not only the first.
Rejected: what the Fetch Standard's "consume body" says, a `TypeError` from the second read on, since the first read disturbs the stream.
`fetch/api/abort/general.any.js` expects the reason both times, and Chrome 159, Firefox 162, and Safari 27.3 all pass it (wpt.fyi, 2026-12-31).
