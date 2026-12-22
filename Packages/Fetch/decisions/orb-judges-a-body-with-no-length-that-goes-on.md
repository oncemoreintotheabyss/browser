# ORB judges a body with no length that goes on past its first 1,024 bytes by those bytes

annevk/orb reads the whole body before asking whether it parses as JavaScript, so a "no-cors" body that never ends (`infinite-slow-response.py`) never answered (#1947).
A streamed body with no `Content-Length` that goes on past the 1,024 bytes ORB peeks at is judged by them instead (`Fetcher+OpaqueResponseBodyStart.swift`): blocked when the rules for an unknown MIME type, scriptable types included, take them for anything but plain text (HTML, XML, PDF, fonts, archives, binary data), or when they start a JSON object or a JSON security prefix; allowed otherwise, as Chromium's sniffing allows.
A body with a `Content-Length`, or one that ends within the peek, is still read whole and parsed, as the algorithm says.
This lets through some cross-origin text that is not a script, which the full check would block; it never blocks a script.
Rejected: a time limit on reading the body, which would judge the same response differently by load; a byte limit, which a slow body may take minutes to reach.
