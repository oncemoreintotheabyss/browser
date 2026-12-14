# Permissions Policy introspection

(issue 333).
The spec leaves "allowed by policy for origin" undefined: a document answers with check permissions policy (9.9), which falls back to the default allowlist; a frame's observable policy has no declarations and was inherited at the declared origin, so it answers with its feature value (9.8), as an opaque declared origin (`data:`, sandboxed) could never be "same origin" with itself here.
`getAllowlistForFeature` returns a declared allowlist even where the feature is not allowed for the document's origin, skipping the spec's step 4, as `permissions-policy-header-policy-declined.https.sub.html` expects; an undeclared feature's allowlist, which the spec leaves undefined, is its default (`*` or the document's origin) when allowed and empty otherwise.
