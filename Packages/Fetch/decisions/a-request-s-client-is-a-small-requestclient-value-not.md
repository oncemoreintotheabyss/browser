# A request's client is a small `RequestClient` value, not an environment settings object

It holds what main fetch's security steps read (the CSP list, the insecure requests policy, the mixed content state) and a `CSPViolationReporter`, an `async` protocol so a document on the main actor can receive violations.
`nil` is a request with no client (the address bar), which none of the checks apply to; the `Upgrade-Insecure-Requests` header still goes on every navigation request, as the spec does not tie it to a client.
The client carries its origin, creation URL, and the policy container's referrer policy too, so a document gives Fetch one value; `Request.policyContainerReferrerPolicy` stays for a request with no client.
Rejected: putting the checks behind a protocol so Fetch need not depend on `WebSecurity` (one implementation, and `WebSecurity` depends only on `WebURL`), and Fetch types mirroring `WebSecurity`'s `CSPList` and `MixedContent`.
