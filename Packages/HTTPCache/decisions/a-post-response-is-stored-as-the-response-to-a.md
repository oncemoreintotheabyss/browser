# A `POST` response is stored, as the response to a `GET` of its URL, only with `max-age` or `Expires` and a `Content-Location` that resolves to the request's URL

Fetch invalidates the URL first (the `POST` is unsafe), then stores it.
