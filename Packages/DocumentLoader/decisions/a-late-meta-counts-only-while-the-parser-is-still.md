# A late `meta` counts only while the parser is still in `head`

(issue 978), as WebKit and Blink do and whatwg/html#6962 proposes, not wherever the tree builder meets it as the standard says; the charset reftests' README asks for this.
`HeadMetaScan` tokenizes the decoded text with the tree builder's raw text switches and stops at a start tag "in head" does not take, at `template` (#6962 stops there; Blink does not take it either), at `</head>`, `</body>`, `</html>`, `</br>`, and at text that is not whitespace.
Rejected: checking where the `meta` ended up in the tree, which cannot tell a `meta` after `</head>` (put back into `head` by "after head") from one before it; Blink's own list of head tags, which keeps `object` and drops `noframes`, `basefont`, and `bgsound` (no test tells them apart).
