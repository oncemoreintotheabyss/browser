# HSTS state comes from an `HSTSStore` the caller gives `Fetcher`, optional, like the cookie store

it belongs to a profile, not a client, and a private window keeps its own.
It is consulted for every request, with or without a client.
A store that throws upgrades nothing and stores nothing.
`Strict-Transport-Security` is stored whatever the credentials mode, since it is not a credential, and "over a secure transport" is a response from an `https` URL: `NetworkFrameworkHTTP` fails a connection whose certificate does not verify, so no response arrives with certificate errors.
