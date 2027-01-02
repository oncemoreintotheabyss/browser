import Testing
import WebURL

@testable import Fetch

/// A WebSocket connection goes through the proxy a request to the same server would, and never
/// around it. https://www.rfc-editor.org/rfc/rfc6455#section-4.1
@Suite struct WebSocketProxyTests {
  /// Opens a connection to `url` over the real network, with `settings`.
  private func open(_ url: String, _ settings: ProxySettings) async throws -> WebSocketChannel {
    let network = NetworkFrameworkHTTP(timeout: .seconds(5), proxySettings: settings)
    return try await Fetcher(network: network).establishWebSocketConnection(
      url: try #require(WebURL(url)), protocols: [],
      client: RequestClient(creationURL: try #require(WebURL("http://page.test/"))))
  }

  /// The proxy that forwards `http` requests carries a `ws` connection in a tunnel, and is
  /// the one to look up the server's name.
  @Test func aWSConnectionTunnelsThroughTheHTTPProxy() async throws {
    let server = try WebSocketTestServer()
    defer { server.stop() }
    let proxy = try TunnelProxy(target: await server.start())
    defer { proxy.stop() }
    let settings = ProxySettings(
      http: ProxyServer(host: "127.0.0.1", port: await proxy.start()))

    let channel = try await open("ws://socket.test:8080/echo", settings)
    try await channel.send(.text("hello"))

    #expect(await channel.receive() == .message(.text("hello")))
    #expect(proxy.requestLines == ["CONNECT socket.test:8080 HTTP/1.1"])
  }

  @Test func aWSSConnectionAsksTheHTTPSProxy() async throws {
    let proxy = try TunnelProxy(target: nil)
    defer { proxy.stop() }
    let settings = ProxySettings(
      https: ProxyServer(host: "127.0.0.1", port: await proxy.start()))

    await #expect(throws: NetworkError.self) {
      _ = try await open("wss://socket.test/", settings)
    }
    #expect(proxy.requestLines.first == "CONNECT socket.test:443 HTTP/1.1")
  }

  /// A SOCKS5 client starts with its version. https://www.rfc-editor.org/rfc/rfc1928#section-3
  @Test func aConnectionAsksTheSOCKSProxy() async throws {
    let proxy = try TunnelProxy(target: nil)
    defer { proxy.stop() }
    let settings = ProxySettings(
      socks: ProxyServer(host: "127.0.0.1", port: await proxy.start()))

    let opening = Task { try await open("ws://socket.test/", settings) }
    let words = try #require(await proxy.nextFirstWords())
    opening.cancel()

    #expect(words.first == 5)
    await #expect(throws: NetworkError.self) { _ = try await opening.value }
  }

  @Test func theAutoConfigurationScriptIsAsked() async throws {
    let proxy = try TunnelProxy(target: nil)
    defer { proxy.stop() }
    let port = await proxy.start()
    var settings = ProxySettings()
    settings.autoConfiguration = ProxyAutoConfiguration(
      script: "function FindProxyForURL(url, host) { return \"PROXY 127.0.0.1:\(port)\"; }")

    await #expect(throws: NetworkError.self) {
      _ = try await open("ws://socket.test/", settings)
    }
    #expect(proxy.requestLines.first == "CONNECT socket.test:80 HTTP/1.1")
  }

  /// A server in the exceptions, as loopback always is, is reached directly.
  @Test func anExceptionGoesDirect() async throws {
    let server = try WebSocketTestServer()
    defer { server.stop() }
    let proxy = try TunnelProxy(target: nil)
    defer { proxy.stop() }
    let settings = ProxySettings(
      http: ProxyServer(host: "127.0.0.1", port: await proxy.start()))

    let channel = try await open("ws://127.0.0.1:\(await server.start())/echo", settings)
    try await channel.send(.text("hello"))

    #expect(await channel.receive() == .message(.text("hello")))
    #expect(proxy.firstWords.isEmpty)
  }

  /// A server named by its address (here one kept for documentation) is no exception, and a
  /// proxy that turns the connection away fails it.
  @Test func anAddressGoesThroughTheProxyToo() async throws {
    let proxy = try TunnelProxy(target: nil)
    defer { proxy.stop() }
    let settings = ProxySettings(
      http: ProxyServer(host: "127.0.0.1", port: await proxy.start()))

    await #expect(throws: NetworkError.self) {
      _ = try await open("ws://192.0.2.1/", settings)
    }
    #expect(proxy.requestLines.first == "CONNECT 192.0.2.1:80 HTTP/1.1")
  }
}
