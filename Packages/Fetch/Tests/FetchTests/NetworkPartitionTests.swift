import Testing
import WebURL

@testable import Fetch
@testable import FetchTestSupport

/// Connections are partitioned by the site of the request's client's top-level origin.
@Suite struct NetworkPartitionTests {
  static func request(topLevel: String?) -> Request {
    var request = HTTP1ClientTests.request()
    if let topLevel {
      let url = WebURL(topLevel)!
      request.client = RequestClient(creationURL: url)
    }
    return request
  }

  static func connections(_ topLevels: [String?]) async throws -> Int {
    // Every connection can answer every request, so only partitions open new ones.
    let response = ScriptedTransport.Turn.respond(try HTTP1Feed.bytes("content-length"))
    let turns = Array(
      repeating: Array(repeating: response, count: topLevels.count), count: topLevels.count)
    let connector = ScriptedConnector(turns)
    let client = HTTP1Client(connector: connector)
    for topLevel in topLevels {
      _ = try await HTTP1ConnectionReuseTests.body(client, Self.request(topLevel: topLevel))
    }
    return connector.transports.count
  }

  @Test func theSameTopLevelSiteSharesConnections() async throws {
    #expect(try await Self.connections(["https://a.example.com/", "https://b.example.com/"]) == 1)
  }

  @Test func anotherTopLevelSiteGetsItsOwn() async throws {
    #expect(try await Self.connections(["https://example.com/", "https://example.org/"]) == 2)
  }

  @Test func aRequestWithoutAClientIsInNoPartition() async throws {
    #expect(try await Self.connections([nil, "https://example.com/", nil]) == 2)
  }

  @Test func anOpaqueTopLevelOriginSharesNothing() async throws {
    #expect(try await Self.connections(["data:text/html,a", "data:text/html,a"]) == 2)
  }
}

/// The key as other packages see it: the same text for requests in the same partition.
@Suite struct NetworkPartitionKeyTextTests {
  static func key(topLevel: String?) -> String? {
    var request = Request(url: WebURL("https://cdn.test/a.js")!)
    if let topLevel { request.client = RequestClient(creationURL: WebURL(topLevel)!) }
    return request.networkPartitionKey
  }

  @Test func isTheSiteOfTheTopLevelOrigin() {
    #expect(Self.key(topLevel: "https://a.example.com/page") == "https://example.com")
    #expect(
      Self.key(topLevel: "https://b.example.com/") == Self.key(topLevel: "https://a.example.com/"))
    #expect(
      Self.key(topLevel: "https://example.org/") != Self.key(topLevel: "https://example.com/"))
  }

  @Test func isNilWithoutAClientAndUniqueForAnOpaqueOrigin() {
    #expect(Self.key(topLevel: nil) == nil)
    let opaque = Self.key(topLevel: "data:text/html,a")
    #expect(opaque != nil)
    #expect(opaque != Self.key(topLevel: "data:text/html,a"))
  }
}
