import Network

/// The real `HTTPNetwork`: HTTP/1.1 over Network.framework connections, TCP for `http` and TLS
/// for `https`. It never follows redirects, keeps no cookies, and has no cache; Fetch does what
/// the standard says about each. App Transport Security applies to `URLSession`, not to
/// Network.framework, so plain `http` works in a sandboxed app.
///
/// Persistent connections are kept and reused per scheme, host, and port; copies of one value
/// share them.
public struct NetworkFrameworkHTTP: HTTPNetwork {
  /// How long to wait for a connection, and for each piece of a response.
  public var timeout: Duration

  private let pool = HTTP1ConnectionPool()

  public init(timeout: Duration = .seconds(60)) {
    self.timeout = timeout
  }

  public func send(_ request: Request) async throws -> Response {
    let connector = NetworkFrameworkConnector(timeout: timeout)
    return try await HTTP1Client(connector: connector, pool: pool).send(request)
  }
}

/// Opens Network.framework connections.
struct NetworkFrameworkConnector: HTTP1Connector {
  var timeout: Duration

  func connect(to endpoint: HTTP1Endpoint) async throws(NetworkError) -> any HTTP1Transport {
    try await NetworkFrameworkTransport.connect(to: endpoint, timeout: timeout)
  }
}

/// Network.framework's errors as `NetworkError` kinds.
enum NetworkErrorMapping {
  static func map(_ error: NWError) -> NetworkError {
    let message = error.localizedDescription
    switch error {
    case .dns: return NetworkError(.cannotFindHost, message)
    case .tls: return NetworkError(.secureConnectionFailed, message)
    case .posix(let code): return NetworkError(kind(of: code), message)
    default: return NetworkError(.other, message)
    }
  }

  static func kind(of code: POSIXErrorCode) -> NetworkError.Kind {
    switch code {
    case .ECONNREFUSED, .EHOSTDOWN: .cannotConnect
    case .ETIMEDOUT: .timedOut
    case .ENETDOWN, .ENETUNREACH, .EHOSTUNREACH: .notConnectedToInternet
    case .ECONNRESET, .ECONNABORTED, .EPIPE, .ENOTCONN: .connectionLost
    case .ECANCELED: .cancelled
    default: .other
    }
  }
}
