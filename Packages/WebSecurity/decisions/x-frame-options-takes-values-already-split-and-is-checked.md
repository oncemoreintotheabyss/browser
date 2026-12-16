# X-Frame-Options takes values already split, and is checked beside frame-ancestors

(issue 1600).
`XFrameOptions.allowsFraming` takes the response's values after Fetch's "get, decode, and split", which the document layer gets from Fetch's header list, so this package does not split header values a third time.
Its tests split with MIMESniffing's public `splitHeaderValue`, a test-only dependency, since Fetch depends on this package.
It returns only whether framing is allowed; the CSP `frame-ancestors` check stays `CSPList.shouldBlockNavigationResponse`, and the caller runs both, as HTML does.
Rejected: one call that runs both checks, which would hide the CSP violations the document layer must report.
