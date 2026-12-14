# A server's 401 is answered in `httpNetworkOrCacheFetch`, as the standard says, with credentials kept beside the URL

(#1033).
The standard sets prompted credentials as the current URL's user name and password; `WebURL` has no setter for them, and they would then show in the response's URL, so `Request` keeps them internally and an authentication fetch sends them as the URL's, in place of an entry (the standard would send the entry again, and a refused entry would be prompted for forever).
An entry is one per realm's protection space, not per origin as the standard says (#1433): the origin and the paths under the challenged URL's directory, widened when the realm is challenged elsewhere, the deepest match winning, as browsers do, so a second realm on an origin does not get the first's credentials.
It is created only when the authentication fetch is not answered 401 again, so a refused credential from an outer authentication fetch never replaces the one that got through.
Rejected: the network layer, as for a proxy's 407: `Authorization` is end to end and belongs in the request's header list, where CORS and redirects see it.
