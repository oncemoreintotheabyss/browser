# The name prefixes follow draft-ietf-httpbis-layered-cookies, the rest stays on draft 22

(issue 1025).
`__Http-` needs `Secure` and `HttpOnly`, so `document.cookie` can never set it.
`__Host-Http-` needs that and the `__Host-` rules.
A nameless cookie's value may not start with `__Http-`.
`__Host-` needs a `Path` attribute whose own value is "/": draft 22 turns `Path=` and a bare `Path` into the default path, so from a page at `/` they used to pass.
These are the prefix rules browsers ship and that newer web-platform-tests check, and each is a few lines in the storage model.
Rejected: moving everything to layered-cookies now.
That draft restructures parsing (paths as segments, a non-ASCII `Path` fails the cookie, an empty `Path` keeps an earlier one) and is still changing, with no numbered revision on 2026-12-12.
Re-read it when it settles.
