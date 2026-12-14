# A `max-age` beyond 2^31 seconds is taken as 2^31, as RFC 9111 section 1.2.2 allows for delta-seconds

A field with a repeated directive (in any case), a valued `includeSubDomains`, or anything outside the grammar is ignored as a whole (6.1 rule 4); only a response's first field line counts (8.1), so Fetch passes the lines uncombined.
