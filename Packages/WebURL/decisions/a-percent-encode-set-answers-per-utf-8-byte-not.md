# A percent-encode set answers per UTF-8 byte, not per code point

Every set in the standard contains all non-ASCII code points, so the two are equivalent and the byte form avoids a second pass.
