# A same-origin `POST` carries `Origin`, after a 307 or 308 too

(#812).
"Append a request `Origin` header" adds it for any method but `GET` and `HEAD` unless the referrer policy says otherwise, so `redirect-origin.any.js`'s "[POST] Redirect 307 Same origin to same origin" and its 308 twin, which expect none, are upstream errata.
Every shipping engine sends it too.
Rejected: following the test against the standard.
