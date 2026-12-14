# Fields are HPACK's `HPACKHeaderField`, and the integers and Huffman code HPACK's

, which RFC 9204 reuses by reference; the static table is QPACK's own, generated from RFC 9204's Appendix A (`QPACKStaticTable+Entries.swift`, joining the values the RFC's table wraps).
Rejected: copying HPACK's primitives here.
