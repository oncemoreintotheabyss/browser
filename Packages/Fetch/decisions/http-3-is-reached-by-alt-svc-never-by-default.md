# HTTP/3 is reached by `Alt-Svc`, never by default, and runs over a small stream protocol (`HTTP3Session`, `HTTP3Stream`) so it is tested against a scripted server

; Network.framework's QUIC sits under it (`NetworkFrameworkQUIC.swift`).
QUIC fails silently on many networks (UDP blocked), so a failed connect falls back to TCP at once and the endpoint is left alone for five minutes (RFC 7838 section 2.4).
On by default since it was tried through the client against cloudflare-quic.com, www.google.com, and http3.is, three requests each, the later ones over HTTP/3 (#552); the hang seen earlier against cloudflare-quic.com was reading QUIC stream metadata to reset a stream, fixed before HTTP/3 landed.
Rejected: racing QUIC and TCP on the first request (Happy Eyeballs for protocols), which opens two connections for every new host; `URLSession`, as for HTTP/1.1 and HTTP/2.
