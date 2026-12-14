# The CORS check landed before the CORS-preflight fetch

(#818).
A simple cross-origin request (a safelisted method and headers) needs only the check, and is most of what pages send in "cors" mode (module scripts, fonts, `crossorigin` images); a request that needs a preflight still fails closed, so nothing reaches a server that has not agreed to see it.
Rejected: waiting to land both together.
