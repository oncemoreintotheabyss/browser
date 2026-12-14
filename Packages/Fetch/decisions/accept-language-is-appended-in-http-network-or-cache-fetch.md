# `Accept-Language` is appended in HTTP-network-or-cache fetch, not in fetch step 13

(#819), so it does not count toward the CORS-safelist's 1,024 bytes, as in Chromium, which adds it in its network stack; `cors-preflight-safelist-value-size.any.js` expects that.
The standard's own note says `fetch()` sends none by default.
`Accept` stays in fetch step 12, as the standard says, but when that step appended it (`Request.hasDefaultAccept`), CORS leaves it out of the request's unsafe header names (`Request.corsUnsafeRequestHeaderNames`, #1357): under the literal standard, ten 128-byte `Content-Language` values make the preflight ask for `accept,content-language`, since the default `*/*` counts toward the 1,024 bytes, while Chrome 159, Safari 27.2, and Firefox all ask for `content-language` alone, as "Combined Content-Language value size above 1024 bytes needs a CORS-preflight" expects.
Rejected: moving `Accept` itself later, against the standard's explicit "must not be included at this point" and the service worker layer that sees it.
The standard's side is #1356.
