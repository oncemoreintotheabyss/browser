# A request's Pragma is not read

RFC 9111 section 5.4 deprecates `Pragma` and drops RFC 7234's rule that a request's `Pragma: no-cache` acts as `Cache-Control: no-cache`.
Firefox ignores it too; Chrome and Safari still validate.
Fetch's own cache modes do not need it: "no-cache" sends `Cache-Control: max-age=0`, and "no-store" and "reload" do not use the cache.
