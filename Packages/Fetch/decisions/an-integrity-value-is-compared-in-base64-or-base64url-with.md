# An integrity value is compared in base64 or base64url, with or without padding

(#1032), as `integrity.sub.any.js` expects and browsers do.
"Parse metadata" splits a hash expression at its first `-` only, so a base64url value keeps its hyphens; an algorithm name matches in any case.
The check runs after the response is filtered, on the internal response, and the bytes it read become the body.
Rejected: comparing the base64 strings as they are, which the spec text says but fails the base64url cases.
