# `URLSessionTransport` uses an ephemeral session per request

and `data(from:)`, which follows redirects.
No cookies or cache survive a load, so nothing outside the standard leaks in before Fetch exists.
Rejected: `URLSession.shared` (its cache and cookie store are process-wide).
