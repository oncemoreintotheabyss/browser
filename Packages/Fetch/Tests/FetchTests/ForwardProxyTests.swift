import Testing

@testable import Fetch
@testable import FetchTestSupport

/// A request to an HTTP proxy that forwards it names its target in absolute form (RFC 9112
/// section 3.2.2), keeping `Host`; to a server, in origin form.
@Suite struct ForwardProxyTests {
  static func firstLine(isForwardProxy: Bool) async throws -> String {
    let connector = ScriptedConnector(
      [[.respond(try HTTP1Feed.bytes("content-length"))]],
      forwardProxy: isForwardProxy ? ProxyServer(host: "proxy.test", port: 3128) : nil)
    _ = try await HTTP1ConnectionReuseTests.body(
      HTTP1Client(connector: connector), HTTP1ClientTests.request("/a?b=1"))
    let sent = String(decoding: connector.transports.first?.sent.first ?? [], as: UTF8.self)
    #expect(sent.contains("\r\nHost: scripted.test\r\n"))
    // "\r\n" is one Character.
    return String(sent.split(separator: "\r\n").first ?? "")
  }

  @Test func aForwardProxyGetsTheAbsoluteForm() async throws {
    let line = try await Self.firstLine(isForwardProxy: true)
    #expect(line == "GET http://scripted.test/a?b=1 HTTP/1.1")
  }

  @Test func aServerGetsTheOriginForm() async throws {
    let line = try await Self.firstLine(isForwardProxy: false)
    #expect(line == "GET /a?b=1 HTTP/1.1")
  }
}
