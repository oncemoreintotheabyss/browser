# The lifetime limit is the recommended 400 days (5.5), applied to `Expires` and `Max-Age` as they are parsed

A non-positive `Max-Age` and anything "earliest representable" is `Date.distantPast`; a session cookie's expiry-time is `Date.distantFuture`.
