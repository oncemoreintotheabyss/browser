import Testing
import WebURL

@testable import Fetch
@testable import FetchTestSupport

/// A redirect's body is read to its end before the redirect is followed, so its connection is
/// free for the next request instead of held until the whole chain returns.
@Suite(.timeLimit(.minutes(1))) struct RedirectConnectionTests {
  /// The HTTP/1.1 client alone, as the network.
  struct HTTP1Network: HTTPNetwork {
    let client: HTTP1Client

    func send(_ request: Request) async throws -> Response {
      try await client.send(request)
    }
  }

  @Test func aRedirectFreesItsConnectionForTheNextHop() async throws {
    let connector = ScriptedConnector([
      [
        .respond(try HTTP1Feed.bytes("redirect-with-body")),
        .respond(try HTTP1Feed.bytes("content-length")),
      ]
    ])
    let client = HTTP1Client(
      connector: connector, pool: HTTP1ConnectionPool(limits: .init(openPerEndpoint: 1)))
    let fetcher = Fetcher(network: HTTP1Network(client: client))

    var request = HTTP1ClientTests.request()
    request.redirectMode = .follow

    let response = await fetcher.fetch(request)

    #expect(response.status == 200)
    #expect(try await response.body?.allBytes() == Array("hello".utf8))
    #expect(
      response.urlList.map(\.serialized) == [
        "http://scripted.test/", "http://scripted.test/next",
      ])
    #expect(connector.transports.count == 1)
  }
}
