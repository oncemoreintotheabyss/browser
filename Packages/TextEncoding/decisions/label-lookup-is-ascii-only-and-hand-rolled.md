# Label lookup is ASCII-only and hand-rolled

strip TAB, LF, FF, CR, SPACE; lowercase A to Z only.
Unicode-aware `lowercased()` would wrongly match labels such as "utf-8" written with U+212A KELVIN SIGN.
