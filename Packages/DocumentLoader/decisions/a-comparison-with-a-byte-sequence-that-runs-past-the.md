# A comparison with a byte sequence that runs past the end does not match

The UTF-16 XML declaration prefixes, `<!--`, and `<meta` followed by a space are compared only when enough bytes remain.
The standard does not say; every such case then falls to a rule that runs out of bytes (or to the next byte), which ends the same way.
