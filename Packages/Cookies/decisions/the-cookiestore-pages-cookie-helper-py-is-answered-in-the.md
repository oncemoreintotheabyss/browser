# The cookiestore pages' cookie_helper.py is answered in the test, against the page's store

`CookieHelperServer` answers the cookiestore pages' `fetch()` to `resources/cookie_helper.py` in the test target, reading and setting cookies in the same store as the page's `cookieStore`.
Rejected: running upstream wptserve and fetching through `Fetch`.
`Fetch` depends on this package, so this package's tests cannot depend on it, and a real server would also need TLS for the HTTPS origin the files require.
The helper is small (echo the `Cookie` header, apply `set-cookie` parameters), so the stand-in follows its Python, including `parse_qs` and `quote` over bytes.
