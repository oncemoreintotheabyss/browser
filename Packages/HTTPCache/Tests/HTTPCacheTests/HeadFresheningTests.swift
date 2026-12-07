import Fetch
import Testing

@testable import HTTPCache

/// A 200 response to `HEAD` freshens the stored `GET` response it describes, and removes one
/// it shows to be out of date (RFC 9111 section 4.3.5).
@Suite struct HeadFresheningTests {
  static func setup(headETag: String) -> PrivateCacheTests.Setup {
    PrivateCacheTests.Setup { request, number in
      if request.method == .head {
        return Response(
          headerList: HeaderList([
            Header(name: "Cache-Control", value: "max-age=100"),
            Header(name: "ETag", value: headETag),
          ]))
      }
      return TestOrigin.ok([("Cache-Control", "max-age=1"), ("ETag", "\"a\"")], number: number)
    }
  }

  @Test func aMatchingHeadResponseFreshensTheStoredResponse() async throws {
    let setup = Self.setup(headETag: "\"a\"")
    _ = try await setup.body()
    setup.clock.advance(seconds: 2)
    _ = try await setup.body { $0.method = .head }
    #expect(try await setup.body() == "response 1")
    #expect(setup.origin.requests.count == 2)
  }

  @Test func aHeadResponseWithAnotherValidatorRemovesIt() async throws {
    let setup = Self.setup(headETag: "\"b\"")
    _ = try await setup.body()
    setup.clock.advance(seconds: 2)
    _ = try await setup.body { $0.method = .head }
    #expect(try await setup.body() == "response 3")
    #expect(setup.origin.requests.last?.headerList.contains("If-None-Match") == false)
  }
}
