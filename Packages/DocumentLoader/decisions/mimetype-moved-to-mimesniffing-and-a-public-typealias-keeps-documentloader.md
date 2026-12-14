# `MIMEType` moved to `MIMESniffing`, and a `public typealias` keeps `DocumentLoader.MIMEType`

The images package and Fetch need the same type.
The alias keeps every caller that names `MIMEType` after `import DocumentLoader` compiling, with or without `import MIMESniffing` beside it (Swift resolves an alias to the type it names, not as a second candidate).
Rejected: `@_exported import`, an underscored attribute that also re-exports everything else.
This supersedes "MIME types are parsed here, not in a package of their own" below.
