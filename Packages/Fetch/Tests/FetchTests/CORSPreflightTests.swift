import Synchronization
import Testing
import WPTPageFetching
import WebURL

@testable import Fetch
@testable import FetchTestSupport

/// The CORS-preflight fetch (https://fetch.spec.whatwg.org/#cors-preflight-fetch) and the
/// CORS-preflight cache, against web-platform-tests' `preflight.py` on wptserve.
@Suite(.enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"))
struct CORSPreflightTests {
  static let page = WebURL("http://page.test/index.html")!

  /// A clock the test moves.
  final class Clock: Sendable {
    let now = Mutex(Duration.zero)
    func advance(_ duration: Duration) { now.withLock { $0 += duration } }
  }

  struct Run {
    let server: WPTServer
    let network: RecordingNetwork
    let clock = Clock()
    let fetcher: Fetcher

    init() throws {
      server = try #require(WPTServer.current)
      network = RecordingNetwork(try server.network())
      let clock = clock
      fetcher = Fetcher(
        network: network,
        corsPreflightCache: CORSPreflightCache(uptime: { clock.now.withLock { $0 } }))
    }

    func fetch(
      _ query: String,
      method: Method = "PUT",
      headers: [(String, String)] = [],
      credentials: CredentialsMode = .sameOrigin
    ) async throws -> Response {
      let path = "/fetch/api/resources/preflight.py?" + query
      var request = Request(url: try server.url("http", path: path))
      request.mode = .cors
      request.origin = .origin(page.origin)
      request.referrer = .noReferrer
      request.isUnsafeRequest = true
      request.method = method
      request.credentialsMode = credentials
      for (name, value) in headers { request.headerList.append(name: name, value: value) }
      let response = await fetcher.fetch(request)
      // Refused by Fetch, not a server that could not be reached.
      if let error = response.networkError { #expect(error.kind == .blocked, "\(error.message)") }
      return response
    }

    var preflights: [Request] { network.requests.filter { $0.method == "OPTIONS" } }
  }

  @Test func anAllowedMethodIsPreflightedThenSent() async throws {
    let run = try Run()
    let response = try await run.fetch("allow_methods=PUT")
    #expect(response.status == 200)
    #expect(run.network.requests.map(\.method) == ["OPTIONS", "PUT"])
    let preflight = try #require(run.preflights.first)
    #expect(preflight.headerList.get("Access-Control-Request-Method") == "PUT")
    #expect(preflight.headerList.get("Accept") == "*/*")
    #expect(preflight.headerList.get("Origin") == "http://page.test")
    #expect(!preflight.headerList.contains("Access-Control-Request-Headers"))
  }

  @Test func aRefusedMethodIsANetworkErrorAndNotSent() async throws {
    let run = try Run()
    let response = try await run.fetch("allow_methods=DELETE")
    #expect(response.isNetworkError)
    #expect(run.network.requests.map(\.method) == ["OPTIONS"])
  }

  @Test func unsafeHeadersAreAskedForSortedAndLowercased() async throws {
    let run = try Run()
    let response = try await run.fetch(
      "allow_headers=x-b,X-A", method: "GET", headers: [("X-B", "1"), ("x-a", "2")])
    #expect(response.status == 200)
    let preflight = try #require(run.preflights.first)
    #expect(preflight.headerList.get("Access-Control-Request-Headers") == "x-a,x-b")
    let refused = try await run.fetch("allow_headers=x-a", method: "GET", headers: [("X-B", "1")])
    #expect(refused.isNetworkError)
  }

  @Test func aWildcardCoversMethodsAndHeadersOnlyWithoutCredentials() async throws {
    let run = try Run()
    let query = "allow_methods=*&allow_headers=*&credentials&origin=http://page.test"
    #expect(try await run.fetch(query, headers: [("X-A", "1")]).status == 200)
    #expect(try await run.fetch(query, credentials: .include).isNetworkError)
    let authorized = try await run.fetch(query, method: "GET", headers: [("Authorization", "a")])
    #expect(authorized.isNetworkError)
  }

  @Test func aPreflightThatIsNotOKIsANetworkError() async throws {
    let run = try Run()
    #expect(try await run.fetch("allow_methods=PUT&preflight_status=204").status == 200)
    #expect(try await run.fetch("allow_methods=PUT&preflight_status=300").isNetworkError)
    #expect(try await run.fetch("allow_methods=PUT&preflight_status=404").isNetworkError)
  }

  @Test func anAnswerIsCachedForItsMaxAge() async throws {
    let run = try Run()
    let query = "allow_methods=PUT&allow_headers=x-a&max_age=10"
    #expect(try await run.fetch(query, headers: [("X-A", "1")]).status == 200)
    #expect(try await run.fetch(query, headers: [("X-A", "1")]).status == 200)
    #expect(run.preflights.count == 1)
    run.clock.advance(.seconds(10))
    #expect(try await run.fetch(query, headers: [("X-A", "1")]).status == 200)
    #expect(run.preflights.count == 2)
  }

  @Test func withoutMaxAgeAnAnswerLastsFiveSeconds() async throws {
    let run = try Run()
    #expect(try await run.fetch("allow_methods=PUT").status == 200)
    run.clock.advance(.seconds(4))
    #expect(try await run.fetch("allow_methods=PUT").status == 200)
    #expect(run.preflights.count == 1)
    run.clock.advance(.seconds(1))
    #expect(try await run.fetch("allow_methods=PUT").status == 200)
    #expect(run.preflights.count == 2)
  }

  @Test func aFailedRequestClearsTheEntriesForItsURL() async throws {
    let run = try Run()
    let query = "allow_methods=PUT&max_age=60"
    #expect(try await run.fetch(query).status == 200)
    #expect(try await run.fetch(query, headers: [("X-A", "1")]).isNetworkError)
    #expect(try await run.fetch(query).status == 200)
    #expect(run.preflights.count == 3)
  }

  @Test func theMaxAgeIsCappedAtTwoHours() async throws {
    let run = try Run()
    let query = "allow_methods=PUT&max_age=86400"
    #expect(try await run.fetch(query).status == 200)
    run.clock.advance(.seconds(7200))
    #expect(try await run.fetch(query).status == 200)
    #expect(run.preflights.count == 2)
  }
}
