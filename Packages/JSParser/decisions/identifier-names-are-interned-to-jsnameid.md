# Identifier names are interned to `JSNameID`

Comparing names is comparing integers, which is what the early errors and later the compiler do constantly.
String values are not interned.
