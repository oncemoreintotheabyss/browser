# The `innerHTML` pages are ported as fixtures of steps, not run

Running them needs JavaScript with the DOM bound, which does not exist.
A fixture names the document, the fragments, and the assertions; `document.createElement` is an element made and not inserted.
`fragment-parse-form-owner-001.html` writes its first case into an iframe with `document.write`, which is a whole-document parse, and its `DOMParser` case is the same parse again, so both are ported as `parseDocument`.
A page's setup markup is cut to what the subtest reads.
Rejected: hand-written Swift tests per subtest, which a ratchet cannot count by upstream name.
