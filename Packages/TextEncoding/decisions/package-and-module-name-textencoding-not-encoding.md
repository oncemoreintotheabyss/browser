# Package and module name `TextEncoding`, not `Encoding`

The main type has to be called `Encoding`, and a module that contains a type of its own name cannot be used for qualification (`Encoding.Encoding` resolves `Encoding` to the type), which Swift has no fix for.
`String.Encoding` in Foundation is nested, so it only shadows inside `extension String`; clients there write `TextEncoding.Encoding`.
Rejected: module `Encoding` with a differently named main type (`TextEncodingKind`, `WHATWGEncoding`), which makes every call site worse to avoid a problem a module name solves.
