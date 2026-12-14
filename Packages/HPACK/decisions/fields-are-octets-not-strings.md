# Fields are octets, not strings

HPACK carries octets, and HTTP/2 values may hold any octet but NUL, CR, and LF; `Fetch` turns them into its isomorphic strings.
