/// Why an HTTP/1.1 response could not be read: it was not HTTP, or the connection ended before
/// it did.
struct HTTP1Failure: Error, Sendable, Equatable, CustomStringConvertible {
  enum Kind: Sendable, Equatable {
    /// The bytes break RFC 9112's grammar or framing, or exceed a limit.
    case malformed
    /// The connection closed before the response was complete.
    case closedEarly
  }

  var kind: Kind
  var description: String

  static func malformed(_ description: String) -> HTTP1Failure {
    HTTP1Failure(kind: .malformed, description: description)
  }

  static func closedEarly(_ description: String) -> HTTP1Failure {
    HTTP1Failure(kind: .closedEarly, description: description)
  }

  /// The network error a fetch ends in.
  var networkError: NetworkError {
    switch kind {
    case .malformed: NetworkError(.badServerResponse, description)
    case .closedEarly: NetworkError(.connectionLost, description)
    }
  }
}

/// How much of a response's framing the parser holds before it gives up: a server that never
/// ends its head or a chunk-size line cannot make the parser buffer without end.
struct HTTP1Limits: Sendable {
  /// The status line and header section, and separately the trailer section, in bytes.
  /// Chromium's limit.
  var headSize = 256 * 1024

  /// A chunk-size line with its extensions, in bytes.
  var chunkSizeLine = 16 * 1024
}
