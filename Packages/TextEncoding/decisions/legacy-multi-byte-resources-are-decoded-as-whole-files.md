# Legacy multi-byte resources are decoded as whole files

with the "decode" hook, using the label in the file's `<meta charset>`, and the spans are cut out of the decoded text.
That is what the browser does upstream, and it exercises sequences next to ASCII markup.
Rejected: decoding each span's `data-bytes` alone, which never puts a `<` after a lead byte.
