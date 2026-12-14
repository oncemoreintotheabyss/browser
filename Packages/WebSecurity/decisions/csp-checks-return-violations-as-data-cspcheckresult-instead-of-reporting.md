# CSP checks return violations as data (`CSPCheckResult`) instead of reporting them: this package has no global object, event loop, or network

The violation's global-dependent fields (`url`, `referrer`, `status`, source position) are filled in by the caller, which has them.
