# Namespaces are static strings on String

The six namespaces are `static let`s on `String`, each named after the spec's term: `.htmlNamespace`, `.mathMLNamespace`, `.svgNamespace`, `.xlinkNamespace`, `.xmlNamespace`, and `.xmlnsNamespace`.
They are strings because DOM stores a namespace as a nullable string and compares it to whatever a script passes in, and as members of `String` they read as `== .htmlNamespace` and `case .svgNamespace:` wherever a `String?` is expected.
Rejected: a caseless `enum Namespace` with DOM's names (`Namespace.html`), which made every file importing both DOM and Infra fail with "ambiguous use of 'Namespace'" while DOM kept its own enum.
Rejected: a `String`-backed enum with a case per namespace, which cannot hold the namespaces scripts make up and would put `.rawValue` at every use.
