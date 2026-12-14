# Strings are taken as UTF-16 code units, not `String`

The engine's string type is not designed yet, JavaScript strings may hold lone surrogates that `String` cannot, and `String.utf16` already is such a collection.
