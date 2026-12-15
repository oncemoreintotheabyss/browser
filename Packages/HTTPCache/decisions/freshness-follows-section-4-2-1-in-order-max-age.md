# Freshness follows section 4.2.1 in order: `max-age`, then `Expires` minus `Date`, then a tenth of the time since `Last-Modified`

for the statuses that allow a heuristic or a `public` response.
Of repeated `max-age` directives the first is used, as section 4.2.1 allows and Chrome and Safari do; rejected: treating the response as stale, which the section also allows, and the last one, which Firefox uses and the section does not allow.
An invalid `max-age`, or an invalid `Expires` (such as `0`), makes the lifetime 0.
`Date` missing or invalid is the time the response was received.
