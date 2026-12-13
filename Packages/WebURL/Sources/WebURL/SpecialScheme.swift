/// The special schemes and their default ports.
/// https://url.spec.whatwg.org/#special-scheme
public enum SpecialScheme: String, CaseIterable, Sendable {
  case file
  case ftp
  case http
  case https
  case secureWebSocket = "wss"
  case webSocket = "ws"

  /// The special scheme with this name, or nil when the scheme is not special.
  public init?(_ scheme: String) {
    self.init(rawValue: scheme)
  }

  /// https://url.spec.whatwg.org/#default-port
  public var defaultPort: UInt16? {
    switch self {
    case .file: nil
    case .ftp: 21
    case .http: 80
    case .https: 443
    case .secureWebSocket: 443
    case .webSocket: 80
    }
  }
}
