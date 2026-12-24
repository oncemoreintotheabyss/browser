import Testing

@testable import Fetch
@testable import FetchTestSupport

/// A stored part of a resource offered to a request for all of it: Fetch asks for the rest,
/// with `If-Range`, and the cache combines the two.
@Suite struct StoredPartTests {
  static func part() -> Response {
    var headerList = HeaderList()
    headerList.append(name: "ETag", value: "\"v1\"")
    headerList.append(name: "Content-Range", value: "bytes 0-4/10")
    return Response(status: 206, headerList: headerList, body: .bytes(Array("01234".utf8)))
  }

  @Test func asksForTheRestAndCombinesTheParts() async throws {
    let cache = FakeCachePartition()
    cache.preload(Self.part(), at: "https://fixture.test/rest", rangeToRequest: "bytes=5-")
    let network = FixtureNetwork()
    let response = await Fetcher(network: network, httpCache: cache).fetch(
      .navigation(to: FetcherTests.web("rest")))
    #expect(response.status == 200)
    #expect(
      String(decoding: try await response.body?.allBytes() ?? [], as: UTF8.self) == "0123456789")
    let sent = try #require(network.requests.first)
    #expect(sent.headerList.get("Range") == "bytes=5-")
    #expect(sent.headerList.get("If-Range") == "\"v1\"")
    #expect(cache.calls.contains("complete"))
  }

  @Test func aWholeAnswerIsStoredAsUsual() async throws {
    let cache = FakeCachePartition()
    cache.preload(Self.part(), at: "https://fixture.test/chunked", rangeToRequest: "bytes=5-")
    let response = await Fetcher(network: FixtureNetwork(), httpCache: cache).fetch(
      .navigation(to: FetcherTests.web("chunked")))
    #expect(response.status == 200)
    #expect(cache.calls.contains("store"))
    #expect(!cache.calls.contains("complete"))
  }
}
