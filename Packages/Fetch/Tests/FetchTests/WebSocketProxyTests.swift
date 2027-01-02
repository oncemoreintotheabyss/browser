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

    await #expect(throws: NetworkError.self) {
      _ = try await open("ws://socket.test/", settings)
    }
    #expect(proxy.firstWords.first?.first == 5)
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

  /// The server could be reached, but the proxy turns the connection away.
  @Test(arguments: [true, false])
  func aProxyThatFailsIsNotGoneAround(isListening: Bool) async throws {
    let server = try WebSocketTestServer()
    defer { server.stop() }
    let proxy = try TunnelProxy(target: nil)
    defer { proxy.stop() }
    let port = isListening ? await proxy.start() : 1
    let url = try #require(WebURL("ws://127.0.0.1:\(await server.start())/echo"))

    await #expect(throws: NetworkError.self) {
      _ = try await WebSocketChannel.open(
        url: url, protocols: [], headers: [], timeout: .seconds(5),
        route: .tunnel(ProxyServer(host: "127.0.0.1", port: port)))
    }
  }
}
