import Testing
import WebURL

@testable import Fetch

/// The HTTP/1.1 client over a scripted server: requests written, responses read, failures
/// as network errors.
@Suite struct HTTP1ClientTests {
  static func request(_ path: String = "/", method: Method = .get) -> Request {
    var request = Request.navigation(to: WebURL("http://scripted.test\(path)")!)
    request.method = method
    return request
  }

  static func failure(_ connector: ScriptedConnector, _ request: Request = request()) async
    -> NetworkError?
  {
    do {
      _ = try await HTTP1Client(connector: connector).send(request)
      return nil
    } catch {
      return error
    }
  }

  @Test func readsTheResponse() async throws {
    let connector = ScriptedConnector([[.respond(try HTTP1Feed.bytes("content-length"))]])
    let response = try await HTTP1Client(connector: connector).send(Self.request("/a?b"))
    #expect(response.status == 200)
    #expect(try await response.body?.allBytes() == Array("hello".utf8))
    let written = String(decoding: connector.transports[0].sent.joined(), as: UTF8.self)
    #expect(written.hasPrefix("GET /a?b HTTP/1.1\r\nHost: scripted.test\r\n"))
  }

  @Test(arguments: ["bad-status-code", "http2-version", "transfer-coding-unsupported"])
  func malformedResponsesAreBadServerResponses(name: String) async throws {
    let connector = ScriptedConnector([[.respond(try HTTP1Feed.bytes(name))]])
    #expect(await Self.failure(connector)?.kind == .badServerResponse)
  }

  @Test(arguments: ["truncated-chunked", "truncated-content-length", "truncated-head"])
  func responsesCutShortAreLostConnections(name: String) async throws {
    let connector = ScriptedConnector([[.respondThenClose(try HTTP1Feed.bytes(name))]])
    #expect(await Self.failure(connector)?.kind == .connectionLost)
  }

  @Test func noResponseAtAllIsALostConnection() async {
    #expect(await Self.failure(ScriptedConnector([[.close]]))?.kind == .connectionLost)
  }

  @Test func connectionFailuresPassThrough() async {
    #expect(await Self.failure(ScriptedConnector([]))?.kind == .cannotConnect)
  }
}
