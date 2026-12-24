import Testing
import WebURL

@testable import Fetch
@testable import FetchTestSupport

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
      let response = try await HTTP1Client(connector: connector).send(request)
      _ = try await response.body?.allBytes()
      return nil
    } catch {
      return error as? NetworkError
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

  @Test(arguments: [
    ("chunked", "hello, world!!!"), ("close-delimited", "until the end"), ("interim", "ok"),
  ])
  func bodiesStreamWhateverTheirFraming(name: String, text: String) async throws {
    let connector = ScriptedConnector(
      [[.respondThenClose(try HTTP1Feed.bytes(name))]], pieceSize: 3)
    let response = try await HTTP1Client(connector: connector).send(Self.request())
    #expect(try await response.body?.allBytes() == Array(text.utf8))
  }

  @Test func theBodyIsReadOnlyAsFastAsItIsConsumed() async throws {
    let connector = ScriptedConnector(
      [[.respond(try HTTP1Feed.bytes("content-length"))]], pieceSize: 1)
    let response = try await HTTP1Client(connector: connector).send(Self.request())
    let transport = connector.transports[0]
    let receivedForTheHead = transport.receiveCount
    guard case .stream(let stream) = response.body else {
      Issue.record("the body is not a stream")
      return
    }
    var iterator = stream.makeAsyncIterator()
    #expect(transport.receiveCount == receivedForTheHead)
    #expect(try await iterator.next() == Array("h".utf8))
    #expect(transport.receiveCount == receivedForTheHead + 1)
  }

  @Test func droppingTheBodyClosesTheConnection() async throws {
    let connector = ScriptedConnector([[.respond(try HTTP1Feed.bytes("content-length"))]])
    var response: Response? = try await HTTP1Client(connector: connector).send(Self.request())
    #expect(response?.status == 200)
    #expect(!connector.transports[0].isClosedByClient)
    response = nil
    #expect(connector.transports[0].isClosedByClient)
  }

  @Test func aBodilessResponseIsBytes() async throws {
    let connector = ScriptedConnector([[.respond(try HTTP1Feed.bytes("not-modified"))]])
    let response = try await HTTP1Client(connector: connector).send(Self.request())
    guard case .bytes(let bytes) = response.body else {
      Issue.record("the body is not bytes")
      return
    }
    #expect(bytes.isEmpty)
  }
}
