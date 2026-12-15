# The Cookie Store API's expires becomes an expiry-time directly, not a cookie-date parsed back

(issue 1620).
"Set a cookie" appends `Expires` as the timestamp "date serialized" to a cookie-date, which the storage model then reads as an expiry-time.
Here the timestamp is rounded to the second, as a cookie-date holds it, and capped at the 400-day limit as `Expires` is (5.5); one before 1601, which no cookie-date can hold, gives no `Expires`.
That is the same expiry-time without writing a cookie-date serializer only to parse its output.
`Max-Age` does go through the attribute parser, from `ToString(maxAge)`, since that is a string already.
