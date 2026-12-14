# Test inputs with lone surrogates are converted to U+FFFD before parsing, in the JSON text, because a Swift `String` cannot hold a lone surrogate and Foundation's JSON parser rejects the file

This is the same conversion JavaScript's USVString applies before `new URL()` sees the string.
The public API takes `String`, so a caller with UTF-16 input (the JavaScript bindings) must do that conversion too.
