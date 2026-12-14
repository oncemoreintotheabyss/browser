# A text document wraps its long lines through a `style` element the loader adds to its `head`

(issue 1263): `pre { word-wrap: break-word; white-space: pre-wrap; }`, Chromium's declarations, in the place HTML's "read text" lets a user agent add content.
Rejected: a `style` attribute on the `pre`, as Chromium does (the standard sanctions the `head`, not the text's element); the engine adding a user agent sheet (another package, and the loader is where "read text" lives); `DocumentParser` adding it (its plain-text parse is the parser's, styling is the user agent's).
Known limit: a response whose CSP blocks inline styles does not wrap, since the sheet is an author `style` element.
