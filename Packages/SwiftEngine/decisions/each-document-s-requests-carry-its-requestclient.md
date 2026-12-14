# Each document's requests carry its `RequestClient`

(issue 668), made by `RequestClient.document(at:headers:metaPolicies:)` from the response's headers: the CSP list from `Content-Security-Policy` and its report-only twin, then the policies of the head's `<meta http-equiv=content-security-policy>` elements (`MetaContentSecurityPolicies`, issue 681; every one found after parsing applies to every subresource, since subresources are fetched after parsing), the referrer policy from the last `<meta name=referrer>` with a policy (`MetaReferrerPolicy`, issue 1437), else `Referrer-Policy`, and the insecure requests policy the CSP list gives.
`FetchedDocument` keeps the headers, and `PagePreparation.prepare(_:client:)` hands the client to the stylesheet and image loaders, which set it on every request, so Fetch enforces CSP, mixed content, and upgrade-insecure-requests on them.
External classic scripts go through Fetch too, as script requests carrying the client (`ScriptFetcher` takes the page's `SubresourceFetching`, not its transport).
A test transport (`TransportSubresourceFetcher`) ignores the client.
Not yet: the violations the client's reporter would receive.
Rejected: building the client inside each loader (two copies of the policy container, which the document owns).
