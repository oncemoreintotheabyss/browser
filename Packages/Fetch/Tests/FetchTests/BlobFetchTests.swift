import Testing
import WebURL

@testable import Fetch
@testable import FetchTestSupport

@Suite struct BlobFetchTests {
  static let url = WebURL("blob:https://fixture.test/7d5f6b0e-5d43-4c1b-9c49-0e8d1d2f0a11")!

  static func fetch(range: String? = nil, method: Method = .get, entry: BlobURLEntry?) async
    -> Response
  {
    var request = Request.navigation(to: url)
    request.method = method
    request.blobURLEntry = entry
    if let range { request.headerList.append(name: "Range", value: range) }
    return await Fetcher(network: FixtureNetwork()).fetch(request)
  }

  static let entry = BlobURLEntry(bytes: Array("Hello, blob".utf8), type: "text/plain")

  @Test func readsTheWholeBlobWithItsLengthAndType() async throws {
    let response = await Self.fetch(entry: Self.entry)
    #expect(response.status == 200)
    #expect(response.headerList.get("Content-Length") == "11")
    #expect(response.headerList.get("Content-Type") == "text/plain")
    #expect(try await response.body?.allBytes() == Self.entry.bytes)
  }

  @Test func withoutAnEntryOrWithAnotherMethodIsANetworkError() async {
    #expect(await Self.fetch(entry: nil).isNetworkError)
    #expect(await Self.fetch(method: .post, entry: Self.entry).isNetworkError)
  }

  @Test func readsTheRangeARangeHeaderAsksFor() async throws {
    let response = await Self.fetch(range: "bytes=7-", entry: Self.entry)
    #expect(response.status == 206)
    #expect(response.headerList.get("Content-Range") == "bytes 7-10/11")
    #expect(response.headerList.get("Content-Length") == "4")
    #expect(try await response.body?.allBytes() == Array("blob".utf8))
    let suffix = await Self.fetch(range: "bytes=-20", entry: Self.entry)
    #expect(suffix.headerList.get("Content-Range") == "bytes 0-10/11")
    let clamped = await Self.fetch(range: "bytes=0-99", entry: Self.entry)
    #expect(clamped.headerList.get("Content-Range") == "bytes 0-10/11")
  }

  @Test func anOpaqueOriginReadsTheBlobItsOwnStoreNamed() async throws {
    var request = Request(url: WebURL("blob:null/7d5f6b0e-5d43-4c1b-9c49-0e8d1d2f0a11")!)
    request.origin = .origin(.opaque)
    request.mode = .cors
    request.blobURLEntry = Self.entry
    let response = await Fetcher(network: FixtureNetwork()).fetch(request)

    #expect(response.status == 200)
    #expect(try await response.body?.allBytes() == Self.entry.bytes)
  }

  @Test func aRangeItCannotSatisfyIsANetworkError() async {
    #expect(await Self.fetch(range: "bytes=11-", entry: Self.entry).isNetworkError)
    #expect(await Self.fetch(range: "bytes=1-2,4-5", entry: Self.entry).isNetworkError)
    #expect(await Self.fetch(range: "items=0-1", entry: Self.entry).isNetworkError)
  }
}
