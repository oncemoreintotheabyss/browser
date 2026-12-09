import Fetch
import Testing

@testable import HTTPCache

/// A stored part that starts the resource is completed by asking only for the rest, and the
/// whole is stored (RFC 9111 section 3.4).
@Suite struct PartialCompletionTests {
  @Test func theRestIsAskedForAndTheWholeIsStored() async throws {
    let setup = PrivateCacheTests.Setup { request, _ in
      let whole = Array("0123456789".utf8)
      var headerList = HeaderList([
        Header(name: "Cache-Control", value: "max-age=100"), Header(name: "ETag", value: "\"v\""),
      ])
      switch request.headerList.get("Range") {
      case "bytes=0-4":
        headerList.append(name: "Content-Range", value: "bytes 0-4/10")
        return Response(status: 206, headerList: headerList, body: .bytes(Array(whole[0...4])))
      case "bytes=5-":
        headerList.append(name: "Content-Range", value: "bytes 5-9/10")
        return Response(status: 206, headerList: headerList, body: .bytes(Array(whole[5...9])))
      default:
        return Response(headerList: headerList, body: .bytes(whole))
      }
    }
    _ = try await setup.body { $0.headerList.set(name: "Range", value: "bytes=0-4") }
    #expect(try await setup.body() == "0123456789")
    #expect(setup.origin.requests.last?.headerList.get("If-Range") == "\"v\"")
    #expect(try await setup.body() == "0123456789")
    #expect(setup.origin.requests.count == 2)
  }
}
