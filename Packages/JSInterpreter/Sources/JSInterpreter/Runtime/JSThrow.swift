import JSHeap

/// An abrupt throw completion: the value a script threw, or an error object
/// the engine made. It travels through Swift as a typed error.
///
/// The value is reachable from no root while it travels, so nothing may
/// reach a safepoint between the throw and the handler that stores it in a
/// register (the run loop does that at once).
public struct JSThrow: Error, Sendable {
  public let value: JSValue

  public init(_ value: JSValue) {
    self.value = value
  }
}

/// What can go wrong running a script, as the embedder sees it.
public enum JSEvaluationError: Error, Sendable {
  /// The source is not a valid Script; the message says why.
  case syntax(String)
  /// The source uses a construct the compiler does not support yet.
  case unsupported(String)
  /// The script threw, and nothing caught it. The value is rooted by the
  /// caller's root scope only as long as it keeps it; print it at once.
  case uncaught(JSValue)
}

/// The kinds of error objects the engine throws itself.
public enum ErrorKind: String, CaseIterable, Sendable {
  case error = "Error"
  case evalError = "EvalError"
  case rangeError = "RangeError"
  case referenceError = "ReferenceError"
  case syntaxError = "SyntaxError"
  case typeError = "TypeError"
  case uriError = "URIError"
}
