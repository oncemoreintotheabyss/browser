# MIME types are parsed here, not in a package of their own

The loader is the only user today.
A Fetch package will need them too; then `MIMEType.swift`, `MIMETypeParser.swift`, and `MIMEType+Extract.swift` move to a `MIMEType` package with their tests.
