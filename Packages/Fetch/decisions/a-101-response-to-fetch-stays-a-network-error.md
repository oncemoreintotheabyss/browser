# A 101 response to `fetch()` stays a network error

(#1028): `1xx-response.any.js` wants it returned with an empty body, which whatwg/fetch#1397 still discusses; the standard reads 1xx as interim.
Its subtest stays an expected failure until the standard settles.
