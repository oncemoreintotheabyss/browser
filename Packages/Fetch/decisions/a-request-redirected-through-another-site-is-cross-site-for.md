# A request redirected through another site is cross-site for SameSite cookies

The owner chose to follow Safari and the Fetch standard (#4134): a request whose redirect-taint is "cross-site" carries no `SameSite=Strict` cookies, and no `Lax` ones unless it is a top-level navigation with a safe method.
The same status decides which cookies its response may set.
Rejected: what draft-ietf-httpbis-rfc6265bis-22 5.2 says and Chrome does, which is to look only at the request's current URL, so that a request sent back to its own site carries every cookie.
The rule also covers a navigation from the address bar, as WebKit's `CachedResourceLoader::updateRequestAfterRedirection` has no exception for one, and Fetch never gives a `GET` request for a document `Strict` cookies.
A site includes its scheme, so a server's redirect from `http:` to `https:` counts as leaving the site; an upgrade the browser makes itself, such as HSTS, is not a redirect.
This covers redirects only: Safari also withholds some `SameSite=None` cookies, and we do not.
