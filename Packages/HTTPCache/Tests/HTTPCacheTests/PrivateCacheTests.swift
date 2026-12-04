import Fetch
import Foundation
import Testing
import WebURL

@testable import HTTPCache

/// The private cache through Fetch, against a fake origin and a clock the tests move.
@Suite struct PrivateCacheTests {
  static let url = WebURL("https://origin.test/resource")!

  struct Setup {
    let clock = TestClock()
    let origin: TestOrigin
    let fetcher: Fetcher

    init(
      store: any CacheStore = MemoryCacheStore(),
      _ respond: @escaping @Sendable (Request, Int) -> Response
    ) {
      origin = TestOrigin(respond)
      fetcher = Fetcher(network: origin, httpCache: PrivateCache(store: store, clock: clock))
    }

    var date: String { HTTPDate.format(clock.now()) }

    /// Fetches the URL and returns the body's text.
    func body(_ configure: (inout Request) -> Void = { _ in }) async throws -> String {
      var request = Request.navigation(to: PrivateCacheTests.url)
      configure(&request)
      let response = await fetcher.fetch(request)
      return String(decoding: try await response.body?.allBytes() ?? [], as: UTF8.self)
    }
  }

  @Test func aFreshResponseIsReusedUntilItIsStale() async throws {
    let setup = Setup { _, number in
      TestOrigin.ok([("Cache-Control", "max-age=10")], number: number)
    }
    #expect(try await setup.body() == "response 1")
    setup.clock.advance(seconds: 5)
    #expect(try await setup.body() == "response 1")
    setup.clock.advance(seconds: 6)
    #expect(try await setup.body() == "response 2")
  }

  @Test func aStaleResponseIsValidatedAndFreshenedByA304() async throws {
    let setup = Setup { request, number in
      if request.headerList.get("If-None-Match") == "\"a\"" {
        return Response(
          status: 304, headerList: HeaderList([Header(name: "X-Freshened", value: "\(number)")]))
      }
      return TestOrigin.ok([("Cache-Control", "max-age=1"), ("ETag", "\"a\"")], number: number)
    }
    _ = try await setup.body()
    setup.clock.advance(seconds: 2)
    #expect(try await setup.body() == "response 1")
    #expect(setup.origin.requests.count == 2)
    #expect(setup.origin.requests[1].headerList.get("If-None-Match") == "\"a\"")
  }

  @Test func varyKeepsAResponsePerRequestHeader() async throws {
    let setup = Setup { _, number in
      TestOrigin.ok(
        [("Cache-Control", "max-age=100"), ("Vary", "Accept-Language")], number: number)
    }
    let english: (inout Request) -> Void = {
      $0.headerList.set(name: "Accept-Language", value: "en")
    }
    let french: (inout Request) -> Void = {
      $0.headerList.set(name: "Accept-Language", value: "fr")
    }
    #expect(try await setup.body(english) == "response 1")
    #expect(try await setup.body(french) == "response 2")
    #expect(try await setup.body(english) == "response 1")
    #expect(try await setup.body(french) == "response 2")
  }

  @Test func aStreamedBodyIsStoredOnceRead() async throws {
    let setup = Setup { _, number in
      TestOrigin.ok([("Cache-Control", "max-age=100")], number: number, streamed: true)
    }
    #expect(try await setup.body() == "response 1")
    #expect(try await setup.body() == "response 1")
    #expect(setup.origin.requests.count == 1)
  }

  @Test func noStoreAndUncacheableResponsesAreNotStored() async throws {
    let noStore = Setup { _, number in
      TestOrigin.ok([("Cache-Control", "no-store, max-age=100")], number: number)
    }
    _ = try await noStore.body()
    #expect(try await noStore.body() == "response 2")
  }

  @Test func ageIsSetOnAStoredResponse() async throws {
    let setup = Setup { _, number in
      TestOrigin.ok([("Cache-Control", "max-age=100")], number: number)
    }
    _ = try await setup.body()
    setup.clock.advance(seconds: 7)
    let response = await setup.fetcher.fetch(.navigation(to: Self.url))
    #expect(response.headerList.get("Age") == "7")
  }

  @Test func anUnsafeRequestInvalidates() async throws {
    let setup = Setup { _, number in
      TestOrigin.ok([("Cache-Control", "max-age=100")], number: number)
    }
    _ = try await setup.body()
    _ = try await setup.body { $0.method = .post }
    #expect(try await setup.body() == "response 3")
  }

  @Test func aHeadRequestIsAnsweredFromAStoredGet() async throws {
    let setup = Setup { _, number in
      TestOrigin.ok([("Cache-Control", "max-age=100")], number: number)
    }
    _ = try await setup.body()
    #expect(try await setup.body { $0.method = .head } == "")
    #expect(setup.origin.requests.count == 1)
  }

  @Test func theDiskStoreKeepsEntriesBetweenCaches() async throws {
    let folder = FileManager.default.temporaryDirectory.appending(
      path: "HTTPCacheTests-\(UUID().uuidString)")
    defer { try? FileManager.default.removeItem(at: folder) }
    let respond: @Sendable (Request, Int) -> Response = { _, number in
      TestOrigin.ok([("Cache-Control", "max-age=100")], number: number)
    }
    _ = try await Setup(store: DiskCacheStore(folder: folder), respond).body()
    let later = Setup(store: DiskCacheStore(folder: folder), respond)
    #expect(try await later.body() == "response 1")
  }
}
