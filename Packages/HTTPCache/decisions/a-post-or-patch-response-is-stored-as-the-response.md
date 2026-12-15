# A `POST` or `PATCH` response is stored, as the response to a `GET` of its URL, only with `max-age` or `Expires` and a `Content-Location` that resolves to the request's URL

RFC 9110 section 9.3.3 allows it for `POST`, and RFC 5789 section 2 for `PATCH`.
Fetch invalidates the URL first (the method is unsafe), then stores it.
