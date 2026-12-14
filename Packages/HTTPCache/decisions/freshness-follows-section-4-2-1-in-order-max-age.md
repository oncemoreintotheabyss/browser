# Freshness follows section 4.2.1 in order: `max-age`, then `Expires` minus `Date`, then a tenth of the time since `Last-Modified`

for the statuses that allow a heuristic or a `public` response.
A repeated or invalid `max-age`, or an invalid `Expires` (such as `0`), makes the lifetime 0.
`Date` missing or invalid is the time the response was received.
