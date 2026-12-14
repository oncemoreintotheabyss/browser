# The encoder adds every literal to the dynamic table, sends a field as an index when a table holds it whole, and Huffman-codes a string unless that is longer

, which is what RFC 7541's own examples do, so Appendix C checks it byte for byte.
Sensitive fields are never indexed and never added.
Rejected for now: heuristics that leave large or one-off values out of the table (as nghttp2 does for some fields); measure first.
