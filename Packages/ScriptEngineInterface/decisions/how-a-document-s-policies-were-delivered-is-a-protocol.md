# How a document's policies were delivered is a protocol of its own, not a Trusted Types check

`ContentSecurityPolicyDelivery.hasHeaderDeliveredPolicy(document:in:)` answers the one question nonce hiding asks of the document's CSP list, and `DocumentHost` carries it as `policyDelivery`.
Rejected: a requirement on `TrustedTypesEnforcement`, which also reads the CSP list, because a page may hide nonces without enforcing Trusted Types, and the protocol's name would stop saying what it is.
Rejected: a stored flag on `DocumentHost`, because a host's iframes and the documents its scripts create have CSP lists of their own, so the answer is per document.
The engine asks on each insertion, as it asks the Trusted Types checks, so it keeps no copy of the page's policies.
