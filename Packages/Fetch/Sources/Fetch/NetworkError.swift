/// Why a fetch ended in a network error. The standard gives callers no reason; a browser shows
/// one to the user, so this rides along on the network error and never reaches a page.
public struct NetworkError: Error, Sendable, Hashable, CustomStringConvertible {
  /// What kind of failure: the thing a browser's error page or a navigation failure keys on.
  public enum Kind: String, Sendable, Hashable {
    /// The request was refused before it was sent: a bad port, a mode or scheme that cannot be
    /// fetched, a redirect the standard forbids, `nosniff`.
    case blocked
    /// The server's response could not be read as HTTP.
    case badServerResponse
    /// The connection was refused or could not be made.
    case cannotConnect
    /// The host name did not resolve.
    case cannotFindHost
    /// The fetch was cancelled.
    case cancelled
    /// The connection closed before the response was complete.
    case connectionLost
    /// A file could not be read.
    case fileNotFound
    /// The device has no network path to the host.
    case notConnectedToInternet
    /// TLS failed: the certificate, the handshake, or the protocol.
    case secureConnectionFailed
    /// The server took too long.
    case timedOut
    /// Anything else.
    case other
  }

  public var kind: Kind
  public var message: String

  public init(_ kind: Kind, _ message: String) {
    self.kind = kind
    self.message = message
  }

  public var description: String { message }
}
