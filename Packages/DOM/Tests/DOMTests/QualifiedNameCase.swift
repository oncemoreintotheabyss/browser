import DOM

/// One row of an upstream table of namespace and qualified name pairs: the
/// arguments, and the error they should be refused with, if any.
struct QualifiedNameCase: Sendable, CustomStringConvertible {
  let namespace: String?
  let qualifiedName: String
  let error: DOMError?

  init(_ namespace: String?, _ qualifiedName: String, _ error: DOMError? = nil) {
    self.namespace = namespace
    self.qualifiedName = qualifiedName
    self.error = error
  }

  var description: String {
    "(\(namespace ?? "nil"), \(Array(qualifiedName.unicodeScalars)))"
  }
}
