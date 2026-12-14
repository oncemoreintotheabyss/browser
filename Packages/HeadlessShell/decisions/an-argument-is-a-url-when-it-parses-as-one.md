# An argument is a URL when it parses as one and is `http`, `https`, or `file`, or contains `://`

; anything else is a path, so `notes:draft.html` is a file.
`ftp://…` is then refused by the loader with a clear message instead of being looked for on disk.
