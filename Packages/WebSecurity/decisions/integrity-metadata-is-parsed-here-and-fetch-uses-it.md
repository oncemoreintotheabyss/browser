# Integrity metadata is parsed here and Fetch uses it

(#1809) Content Security Policy matches a request's integrity metadata against hash sources, and Fetch checks a response's body against it, so both need Subresource Integrity's "parse metadata".
Fetch already depends on this package, so `IntegrityMetadata` lives here, public.
Policies therefore drop an expression with a malformed value, as Fetch's decision on integrity metadata says browsers do, and the hashes that remain must all be in the source list.
Rejected: a package of its own, for one small file with two users.
Rejected: a parser passed in by the caller, since this package cannot depend on Fetch and every caller would pass the same one.
