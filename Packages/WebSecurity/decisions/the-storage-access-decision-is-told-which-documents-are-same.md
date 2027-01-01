# The storage access decision is told which documents are same site

(issue 2671).
`StorageAccessContext` and `StorageAccessEligibility.Client` take "same site", "same authority", and "cross-site" as answers, not as sites to compare.
Cookies owns what a site is (`Site`, over the public suffix list), and a second implementation here could disagree with the cookies actually sent.
Rejected: depending on Cookies, which would bring its store in for one comparison.
`storage-access` is not in `PermissionsPolicyRegistry.standard` until a page can call the API (#2673), since `document.permissionsPolicy.features()` tells pages what the browser supports.
