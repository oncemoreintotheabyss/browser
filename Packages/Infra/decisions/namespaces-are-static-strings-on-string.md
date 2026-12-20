# Namespaces are String constants on a Namespace enum

The six namespaces are `static let` `String`s on a caseless `public enum Namespace`, with the same names DOM's own `Namespace` had, so that a package moving to Infra's deletes its copy and changes no call site.
They are strings because DOM stores a namespace as a nullable string and compares it to whatever a script passes in.
Rejected: a `String`-backed enum with a case per namespace, which cannot hold the namespaces scripts make up and would put `.rawValue` at every use.
Rejected: static constants on `String` (`String.htmlNamespace`), which crowd every string's completions with six URLs.
