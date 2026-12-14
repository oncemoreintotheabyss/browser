# Header names and values are `String`s whose code points are the bytes

(isomorphic decoding), not `[UInt8]`.
Every comparison the standard makes is byte-case-insensitive ASCII, which these strings compare exactly, and Latin-1 bytes survive.
Validity (`Header.isName`, `isValue`) is checked where outside input comes in, not on every construction.
