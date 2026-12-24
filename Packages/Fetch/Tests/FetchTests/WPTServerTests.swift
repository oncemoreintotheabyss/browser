import Testing
import WPTPageFetching
import WebURL

@testable import Fetch
@testable import FetchTestSupport

/// Fetch reaches wptserve, run beside the tests by `script/wpt-server`, by WPT host name over
/// http, https, and h2, trusting its test certificate authority. Skipped without wptserve
/// (a plain `swift test`), except in CI, where a missing server fails them.
@Suite(.enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"))
struct WPTServerTests {
  static func fetch(_ url: WebURL) async throws -> Response {
    let server = try #require(WPTServer.current)
    let fetcher = Fetcher(network: try server.network(), cookieStore: nil)
    return await fetcher.fetch(.navigation(to: url))
  }

  @Test(
    arguments: [
      ("http", nil), ("http", "www1"), ("https", nil), ("https", "www2"), ("h2", nil),
    ] as [(String, String?)])
  func fetchesAStaticFile(scheme: String, subdomain: String?) async throws {
    let server = try #require(WPTServer.current)
    let url = try server.url(scheme, subdomain: subdomain, path: "/fetch/api/resources/top.txt")
    let response = try await Self.fetch(url)
    #expect(response.networkError?.message == nil)
    #expect(response.status == 200)
    #expect(try await response.body?.allBytes() == Array("top".utf8))
  }

  @Test func reachesTheAlternateHost() async throws {
    let server = try #require(WPTServer.current)
    let host = try #require(server.alternateHosts["alt"])
    let url = try server.url("https", host: host, path: "/fetch/api/resources/top.txt")
    let response = try await Self.fetch(url)
    #expect(response.status == 200)
  }

  @Test func namesDoNotResolveWithoutTestAccess() async throws {
    let server = try #require(WPTServer.current)
    let url = try server.url("http", path: "/fetch/api/resources/top.txt")
    let fetcher = Fetcher(network: NetworkFrameworkHTTP(timeout: .seconds(10)))
    let response = await fetcher.fetch(.navigation(to: url))
    #expect(response.networkError?.kind == .cannotFindHost)
  }
}
