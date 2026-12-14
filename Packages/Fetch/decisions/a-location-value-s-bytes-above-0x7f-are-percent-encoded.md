# A `Location` value's bytes above 0x7F are percent-encoded before it is parsed as a URL

(#1028), UTF-8 or not, as browsers do (whatwg/fetch#883, `redirect-location-escape.tentative.any.js`).
Rejected: UTF-8 decoding it first, which turns invalid bytes into U+FFFD and changes where the redirect goes.
