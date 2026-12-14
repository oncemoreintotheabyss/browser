# A CSP directive whose name or value holds an ASCII control character other than whitespace is ignored, beyond the spec's parse algorithm (which would keep it and match nothing, blocking everything)

The directive grammar forbids such characters, browsers drop the directive, and `parsing/invalid-bytes.html` and `generic/only-valid-whitespaces-are-allowed.html` (U+000B) expect it.
