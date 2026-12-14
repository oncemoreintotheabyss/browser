# A response without a parsable `Content-Type` is HTML

, and so is a file whose extension names no MIME type.
The standard runs MIME sniffing there; until that exists, HTML is what this tool is for.
A file's type comes from its extension through UniformTypeIdentifiers, which is what a browser does for `file` URLs.
