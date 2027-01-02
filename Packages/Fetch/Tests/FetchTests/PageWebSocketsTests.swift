import DOM
import Network
import PageFetching
import ScriptEngineInterface
import Testing
import WebURL

@testable import Fetch

/// A page's `wss:` connections (`PageWebSockets`), against a server on this Mac with wptserve's
/// certificate.
@MainActor
@Suite struct PageWebSocketsTests {
  /// Opens connections, trusting wptserve's certificate authority when it is told to.
  private struct TLSNetwork: HTTPNetwork {
    let trustsAuthority: Bool

    func send(_ request: Request) async throws -> Response {
      throw NetworkError(.cannotFindHost, "this network has only WebSockets")
    }

    func openWebSocket(_ request: Request) async throws -> Response {
      var url = request.currentURL
      url.attributes.protocol = "wss"
      let tls = trustsAuthority ? try WPTCertificate.clientOptions() : NWProtocolTLS.Options()
      let channel = try await WebSocketChannel.open(
        url: url, protocols: [], headers: request.headerList, timeout: .seconds(5), tls: tls)
      var response = Response(status: 101)
      response.urlList = request.urlList
      response.webSocketChannel = channel
      return response
    }
  }

  /// What a `WebSocket` is told, a word or message each.
  private final class Listener: WebSocketClient {
    let events: AsyncStream<String>
    private let continuation: AsyncStream<String>.Continuation

    init() {
      (events, continuation) = AsyncStream.makeStream()
    }

    func connectionEstablished(protocol: String, extensions: String) {
      continuation.yield("open")
    }

    func received(_ message: WebSocketMessage) {
      if case .text(let text) = message { continuation.yield(text) }
    }

    func failed() { continuation.yield("fail") }

    func closed(code: Int, reason: String, wasClean: Bool) {
      continuation.yield("close \(code)")
      continuation.finish()
    }

    func report(_ violations: [SecurityPolicyViolation]) { continuation.yield("violation") }
  }

  /// What happens to a connection to a `wss` server that is sent "hello" and then closed.
  private func events(trustingTheServer trusts: Bool) async throws -> [String] {
    let server = try WebSocketTestServer(tls: WPTCertificate.serverOptions())
    defer { server.stop() }
    let port = await server.start()
    let sockets = PageWebSockets(
      fetcher: Fetcher(network: TLSNetwork(trustsAuthority: trusts)),
      client: RequestClient(creationURL: try #require(WebURL("https://page.test/"))))
    let listener = Listener()
    var tree = DOMTree()
    let document = tree.createDocument(language: .html)
    let socket = sockets.connect(
      WebSocketRequest(url: "wss://127.0.0.1:\(port)/"), document: document, in: tree,
      client: listener)
    var events: [String] = []
    for await event in listener.events {
      events.append(event)
      if event == "open" { socket.send(.text("hello")) }
      if event == "hello" { socket.close(code: 1000, reason: "") }
    }
    return events
  }

  @Test func aSecureConnectionOpensWhenItsCertificateIsTrusted() async throws {
    #expect(try await events(trustingTheServer: true) == ["open", "hello", "close 1000"])
  }

  @Test func aSecureConnectionFailsWhenItsCertificateIsNotTrusted() async throws {
    #expect(try await events(trustingTheServer: false) == ["fail", "close 1006"])
  }
}
