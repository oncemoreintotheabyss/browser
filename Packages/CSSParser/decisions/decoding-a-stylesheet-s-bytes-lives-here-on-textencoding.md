# Decoding a stylesheet's bytes lives here, on TextEncoding

Section 3.2 is CSS Syntax's own algorithm, and both the Swift engine (over Fetch) and RenderPage (from files) need it.
Rejected: a copy in each loader, and Style, whose loader protocol already takes decoded text.
A `@charset` rule must use double quotes and end within the first 1024 bytes, byte for byte, as the specification says.
