import Fetch
import Testing

@testable import HTTPCache

/// Range requests answered from the cache (RFC 9111 section 3.4): from a stored complete
/// response, or from a stored 206 whose `Content-Range` holds the bytes; never a stored 206 for
/// a request without `Range`.
@Suite struct PartialContentTests {
  /// "0123456789", whole or the part a request's range asks for, from the origin; the number of
  /// the response is in `X-Number`.
  static func setup(partial: Bool) -> PrivateCacheTests.Setup {
    PrivateCacheTests.Setup { request, number in
      let whole = Array("0123456789".utf8)
      var headerList = HeaderList([
        Header(name: "Cache-Control", value: "max-age=100"),
        Header(name: "X-Number", value: "\(number)"),
      ])
      guard partial, let range = request.headerList.get("Range") else {
        return Response(headerList: headerList, body: .bytes(whole))
      }
      // The origin only ever answers bytes 2 to 7 to these tests.
      #expect(range == "bytes=2-7")
      headerList.append(name: "Content-Range", value: "bytes 2-7/10")
      return Response(status: 206, headerList: headerList, body: .bytes(Array(whole[2...7])))
    }
  }

  static func fetch(_ setup: PrivateCacheTests.Setup, range: String?) async throws -> Response {
    var request = Request.navigation(to: PrivateCacheTests.url)
    if let range { request.headerList.set(name: "Range", value: range) }
    return await setup.fetcher.fetch(request)
  }

  static func text(_ response: Response) async throws -> String {
    String(decoding: try await response.body?.allBytes() ?? [], as: UTF8.self)
  }

  @Test func aRangeIsServedFromAStoredCompleteResponse() async throws {
    let setup = Self.setup(partial: false)
    _ = try await Self.fetch(setup, range: nil)
    let response = try await Self.fetch(setup, range: "bytes=-3")
    #expect(response.status == 206)
    #expect(response.headerList.get("Content-Range") == "bytes 7-9/10")
    #expect(try await Self.text(response) == "789")
    #expect(setup.origin.requests.count == 1)
  }

  @Test func aSmallerRangeIsServedFromAStored206() async throws {
    let setup = Self.setup(partial: true)
    _ = try await Self.fetch(setup, range: "bytes=2-7")
    let response = try await Self.fetch(setup, range: "bytes=3-5")
    #expect(response.status == 206)
    #expect(response.headerList.get("Content-Range") == "bytes 3-5/10")
    #expect(try await Self.text(response) == "345")
    #expect(setup.origin.requests.count == 1)
  }

  @Test func aWholeRequestIsNeverGivenAStored206() async throws {
    let setup = Self.setup(partial: true)
    _ = try await Self.fetch(setup, range: "bytes=2-7")
    let response = try await Self.fetch(setup, range: nil)
    #expect(response.status == 200)
    #expect(try await Self.text(response) == "0123456789")
  }

  @Test func contentRangeMustMatchItsBody() {
    #expect(
      StoredRange.contentRange("bytes 4-9/10") == StoredRange(first: 4, last: 9, completeLength: 10)
    )
    #expect(StoredRange.contentRange("bytes 4-9/*")?.completeLength == nil)
    #expect(StoredRange.contentRange("bytes 9-4/10") == nil)
    #expect(StoredRange.contentRange("bytes 4-10/10") == nil)
    let headers = HeaderList([Header(name: "Content-Range", value: "bytes 4-9/10")])
    #expect(StoredRange(status: 206, headerList: headers, bodyLength: 5) == nil)
  }
}
