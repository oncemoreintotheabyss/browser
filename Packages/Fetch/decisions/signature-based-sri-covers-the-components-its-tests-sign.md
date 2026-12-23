# Signature-based SRI covers the components its tests sign

(#2171.)
The signature base gives fields (combined, or with `sf` a dictionary serialized again, from the request with `req`), `@status`, and the request's `@authority`, `@method`, `@path`, `@query`, `@request-target`, `@scheme`, and `@target-uri` with `req`.
A component it cannot give fails its signature, and so the response: `@query-param`, and the `bs`, `key`, and `tr` field parameters.
`sf` reads a field as a dictionary, the type of `Unencoded-Digest`, the only structured field the profile requires; another structured field type fails.
Only `expires` is checked; a `created` in the future is accepted.
A response with `Signature-Input` but no enforceable `Unencoded-Digest` fails, as the draft's server-initiated check says; one without `Signature-Input` passes.
The `Accept-Signature` header is added in HTTP-network-or-cache fetch, after the CORS check has looked at the request's headers, so it never asks for a preflight; duplicate keys are asked for once, as upstream's `accept-signature` test expects.
Rejected: following the draft's "parse metadata", which as written skips every signature algorithm and so would never check a client-initiated signature.
