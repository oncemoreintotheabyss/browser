import Foundation
import Network
import Security
import Synchronization
import WebURL

/// A Network.framework connection as an `HTTP1Transport`: TCP for `http`, TLS for `https`.
/// Connecting, and each wait for bytes, give up after the timeout.
final class NetworkFrameworkTransport: HTTP1Transport {
  private let connection: NWConnection
  private let queue = DispatchQueue(label: "Fetch.NetworkFrameworkTransport")
  private let timeout: Duration
  /// Set once the server has closed its side; later receives end at once.
  private let isReceiveComplete = Atomic(false)

  /// The HTTP proxy the connection goes to, which forwards requests.
  let forwardProxy: ProxyServer?

  private init(connection: NWConnection, timeout: Duration, forwardProxy: ProxyServer?) {
    self.connection = connection
    self.timeout = timeout
    self.forwardProxy = forwardProxy
  }

  /// A connection to `endpoint`, once it is ready. For `https`, `applicationProtocols` are
  /// offered by ALPN, most preferred first; none offers nothing, which a server takes as
  /// `http/1.1`.
  static func connect(
    to endpoint: HTTP1Endpoint,
    timeout: Duration,
    applicationProtocols: [String] = [],
    route: ProxyRoute = .direct,
    testServer: TestServerAccess? = nil
  ) async throws(NetworkError) -> NetworkFrameworkTransport {
    if case .forward(let proxy) = route {
      return try await connect(to: proxy, timeout: timeout, testServer: testServer)
    }
    guard let port = NWEndpoint.Port(rawValue: endpoint.port) else {
      throw NetworkError(.blocked, "port \(endpoint.port) is not usable")
    }
    var host = endpointHost(endpoint.host)
    let tls = NWProtocolTLS.Options()
    if let testServer, testServer.serves(endpoint.host) {
      testServer.configure(tls, for: host, queue: testServerQueue)
      host = "127.0.0.1"
    }
    let parameters =
      endpoint.isSecure ? tlsParameters(tls, applicationProtocols) : NWParameters.tcp
    if let proxy = proxyConfiguration(route) {
      let context = NWParameters.PrivacyContext(description: "Fetch proxy")
      context.proxyConfigurations = [proxy]
      parameters.setPrivacyContext(context)
    }
    let connection = NWConnection(host: NWEndpoint.Host(host), port: port, using: parameters)
    let transport = NetworkFrameworkTransport(
      connection: connection, timeout: timeout, forwardProxy: nil)
    try await transport.start()
    return transport
  }

  /// A TCP connection to an HTTP proxy that forwards `http` requests. In tests, wptserve can
  /// be the proxy, reached by its host name as any of its endpoints is.
  private static func connect(
    to proxy: ProxyServer, timeout: Duration, testServer: TestServerAccess?
  ) async throws(NetworkError) -> NetworkFrameworkTransport {
    guard let port = NWEndpoint.Port(rawValue: proxy.port) else {
      throw NetworkError(.blocked, "proxy port \(proxy.port) is not usable")
    }
    let isTestServer = testServer?.serves(name: proxy.host) ?? false
    let host = isTestServer ? "127.0.0.1" : proxy.host
    let connection = NWConnection(host: NWEndpoint.Host(host), port: port, using: .tcp)
    let transport = NetworkFrameworkTransport(
      connection: connection, timeout: timeout, forwardProxy: proxy)
    try await transport.start()
    return transport
  }

  /// Network.framework's proxy for a CONNECT tunnel or SOCKS; nil for a direct connection.
  private static func proxyConfiguration(_ route: ProxyRoute) -> ProxyConfiguration? {
    switch route {
    case .direct, .forward: return nil
    case .tunnel(let proxy):
      return ProxyConfiguration(
        httpCONNECTProxy: .hostPort(
          host: NWEndpoint.Host(proxy.host), port: NWEndpoint.Port(rawValue: proxy.port) ?? 80))
    case .socks(let proxy):
      return ProxyConfiguration(
        socksv5Proxy: .hostPort(
          host: NWEndpoint.Host(proxy.host), port: NWEndpoint.Port(rawValue: proxy.port) ?? 1080))
    }
  }

  /// Where `TestServerAccess` checks wptserve's certificates.
  private static let testServerQueue = DispatchQueue(label: "Fetch.TestServerAccess")

  private static func tlsParameters(
    _ tls: NWProtocolTLS.Options, _ applicationProtocols: [String]
  ) -> NWParameters {
    for name in applicationProtocols {
      sec_protocol_options_add_tls_application_protocol(tls.securityProtocolOptions, name)
    }
    return NWParameters(tls: tls)
  }

  /// The protocol the server chose by ALPN, such as `h2`; nil when none was negotiated.
  var negotiatedProtocol: String? {
    guard
      let metadata = connection.metadata(definition: NWProtocolTLS.definition)
        as? NWProtocolTLS.Metadata,
      let name = sec_protocol_metadata_copy_negotiated_protocol(metadata.securityProtocolMetadata)
    else { return nil }
    // The copy is ours to free.
    defer { free(UnsafeMutablePointer(mutating: name)) }
    return String(cString: name)
  }

  /// A host as Network.framework wants it: IPv6 without brackets.
  static func endpointHost(_ host: WebURL.Host) -> String {
    if case .ipv6(let address) = host { return address.serialized }
    return host.serialized
  }

  private func start() async throws(NetworkError) {
    let ready = OneShotResult<Void>()
    try await ready.wait(
      start: {
        connection.stateUpdateHandler = { state in
          switch state {
          case .ready: ready.deliver(.success(()))
          case .waiting(let error), .failed(let error):
            ready.deliver(.failure(NetworkErrorMapping.map(error)))
          case .cancelled:
            ready.deliver(.failure(NetworkError(.cancelled, "the connection was cancelled")))
          default: break
          }
        }
        connection.start(queue: queue)
        giveUp(ready, after: "no connection")
      },
      onCancel: { [connection] in connection.cancel() })
  }

  func send(_ bytes: [UInt8]) async throws(NetworkError) {
    let sent = OneShotResult<Void>()
    try await sent.wait(
      start: {
        connection.send(
          content: Data(bytes),
          completion: .contentProcessed { error in
            sent.deliver(error.map { .failure(NetworkErrorMapping.map($0)) } ?? .success(()))
          })
      },
      onCancel: close)
  }

  func receive() async throws(NetworkError) -> [UInt8]? {
    if isReceiveComplete.load(ordering: .relaxed) { return nil }
    let received = OneShotResult<[UInt8]?>()
    return try await received.wait(
      start: {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65_536) {
          [self] data, _, isComplete, error in
          if isComplete { isReceiveComplete.store(true, ordering: .relaxed) }
          if let data, !data.isEmpty {
            received.deliver(.success(Array(data)))
          } else if let error {
            received.deliver(.failure(NetworkErrorMapping.map(error)))
          } else {
            received.deliver(.success(nil))
          }
        }
        giveUp(received, after: "no response")
      },
      onCancel: close)
  }

  func close() {
    connection.cancel()
  }

  /// Fails `result` with a timeout, and closes the connection, unless it is delivered first.
  private func giveUp<Success>(_ result: OneShotResult<Success>, after what: String) {
    let seconds = Double(timeout.components.seconds)
    queue.asyncAfter(deadline: .now() + seconds) { [connection] in
      let error = NetworkError(.timedOut, "\(what) within \(Int(seconds)) seconds")
      if result.deliver(.failure(error)) { connection.cancel() }
    }
  }
}
