# String and template values are `[UInt16]`, not `String`

ECMAScript strings are UTF-16 code unit sequences and may hold lone surrogates (`"\uD800"`), which a Swift `String` cannot.
