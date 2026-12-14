# `content-type/response.window.js` "combined" with `text/html;x="` and `text/plain` stays an expected failure

(#1028): `content-type.py` joins the values with `,`, but the data expects the comma and space that header-list combining inserts, so the test can only pass by mangling the header.
