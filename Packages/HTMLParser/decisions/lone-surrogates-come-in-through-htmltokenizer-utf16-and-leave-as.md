# Lone surrogates come in through `HTMLTokenizer(utf16:)`, and leave as U+FFFD

(issue 970).
Only a script's string can hold one (decoders replace them), so `document.write()` will hand its UTF-16 to that entry point: each lone surrogate is a `surrogate-in-input-stream` error at its own position and is tokenized as U+FFFD.
The standard keeps the surrogate in the token; tokens hold `Unicode.Scalar` and `String`, which cannot, and the DOM's character data cannot either (issue 429).
The `String` entry point, which every decoded document uses, is unchanged.
Rejected: tokenizing UTF-16 code units or raw `UInt32` code points throughout, which would make every token carry non-`String` text for an input only scripts make; leaving the four html5lib tests listed, when the error is cheap to report.
