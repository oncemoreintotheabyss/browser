import Foundation
import Network
import Synchronization
import WebURL

/// The real `HTTPNetwork`: HTTP/1.1 over a Network.framework connection, TCP for `http` and
/// TLS for `https`, one request per connection. It never follows redirects, keeps no cookies,
/// and has no cache; Fetch does what the standard says about each. App Transport Security
/// applies to `URLSession`, not to Network.framework, so plain `http` works in a sandboxed app.
public struct NetworkFrameworkHTTP: HTTPNetwork {
  /// How long a request may take, from connecting to the end of the response.
  public var timeout: Duration

  public init(timeout: Duration = .seconds(60)) {
    self.timeout = timeout
  }

  public func send(_ request: Request) async throws -> Response {
    let url = request.currentURL
    guard url.scheme == "http" || url.scheme == "https", let host = url.host else {
      throw NetworkError(.blocked, "\(url.serialized) is not an HTTP(S) URL with a host")
    }
    let defaultPort: UInt16 = url.scheme == "https" ? 443 : 80
    guard let port = NWEndpoint.Port(rawValue: url.port ?? defaultPort) else {
      throw NetworkError(.blocked, "\(url.serialized) has no usable port")
    }
    let connection = NWConnection(
      host: NWEndpoint.Host(Self.endpointHost(host)),
      port: port,
      using: url.scheme == "https" ? .tls : .tcp
    )
    let exchange = HTTPExchange(
      connection: connection,
      parser: HTTP1ResponseParser(isHeadRequest: request.method == .head)
    )
    return try await withTaskCancellationHandler {
      try await exchange.run(sending: HTTP1Request.bytes(for: request), timeout: timeout)
    } onCancel: {
      exchange.finish(.failure(NetworkError(.cancelled, "the fetch was cancelled")))
    }
  }

  /// A host as Network.framework wants it: IPv6 without brackets.
  static func endpointHost(_ host: WebURL.Host) -> String {
    if case .ipv6(let address) = host { return address.serialized }
    return host.serialized
  }
}

/// One request and its response on one connection.
final class HTTPExchange: Sendable {
  private struct State: Sendable {
    var parser: HTTP1ResponseParser
    var continuation: CheckedContinuation<Response, any Error>?
    var isFinished = false
  }

  private let connection: NWConnection
  private let queue = DispatchQueue(label: "Fetch.HTTPExchange")
  private let state: Mutex<State>

  init(connection: NWConnection, parser: HTTP1ResponseParser) {
    self.connection = connection
    state = Mutex(State(parser: parser))
  }

  func run(sending bytes: [UInt8], timeout: Duration) async throws -> Response {
    try await withCheckedThrowingContinuation { continuation in
      let isFinished = state.withLock { state in
        state.continuation = continuation
        return state.isFinished
      }
      guard !isFinished else {
        continuation.resume(throwing: NetworkError(.cancelled, "the fetch was cancelled"))
        return
      }
      connection.stateUpdateHandler = { [self] newState in
        switch newState {
        case .ready: send(bytes)
        case .waiting(let error), .failed(let error):
          finish(.failure(NetworkErrorMapping.map(error)))
        default: break
        }
      }
      connection.start(queue: queue)
      let seconds = Double(timeout.components.seconds)
      queue.asyncAfter(deadline: .now() + seconds) { [self] in
        finish(
          .failure(NetworkError(.timedOut, "no complete response within \(Int(seconds)) seconds")))
      }
    }
  }

  private func send(_ bytes: [UInt8]) {
    connection.send(
      content: Data(bytes),
      completion: .contentProcessed { [self] error in
        if let error {
          finish(.failure(NetworkErrorMapping.map(error)))
        } else {
          receive()
        }
      })
  }

  private func receive() {
    connection.receive(
      minimumIncompleteLength: 1,
      maximumLength: 65_536,
      completion: received
    )
  }

  /// Feeds what arrived to the parser; finishes with the response once it is complete.
  private func received(
    _ data: Data?,
    _ context: NWConnection.ContentContext?,
    _ isComplete: Bool,
    _ error: NWError?
  ) {
    if let error {
      finish(.failure(NetworkErrorMapping.map(error)))
      return
    }
    let result = state.withLock { state -> Result<Response, any Error>? in
      if let data { state.parser.append(data) }
      do throws(HTTP1Failure) {
        guard let response = try state.parser.response(isEndOfStream: isComplete) else {
          return nil
        }
        return .success(response)
      } catch {
        return .failure(error.networkError)
      }
    }
    if let result {
      finish(result)
    } else if isComplete {
      finish(.failure(NetworkError(.connectionLost, "the connection closed early")))
    } else {
      receive()
    }
  }

  /// Hands the result to the waiting fetch, once, and closes the connection.
  func finish(_ result: Result<Response, any Error>) {
    let continuation = state.withLock { state -> CheckedContinuation<Response, any Error>? in
      guard !state.isFinished else { return nil }
      state.isFinished = true
      defer { state.continuation = nil }
      return state.continuation
    }
    connection.cancel()
    continuation?.resume(with: result)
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
