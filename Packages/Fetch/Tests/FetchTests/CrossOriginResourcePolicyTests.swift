import Testing
import WPTPageFetching
import WebURL

@testable import Fetch
@testable import FetchTestSupport

/// The cross-origin resource policy check
/// (https://fetch.spec.whatwg.org/#cross-origin-resource-policy-check) on "no-cors" responses,
/// for a page on wptserve's main host and web-platform-tests' `top.txt`, to which a wptserve
/// pipe adds a `Cross-Origin-Resource-Policy` header.
@Suite(.enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"))
struct CrossOriginResourcePolicyTests {
  private let server: WPTServer
  private let page: WebURL

  init() throws {
    server = try #require(WPTServer.current)
    page = try server.url("http", path: "/index.html")
  }

  /// Where the page's resource is.
  private enum Place {
    case otherSite, sameOrigin, sameSite, sameSiteOverHTTPS
  }

  /// `top.txt` at `place`, with `policy` as its `Cross-Origin-Resource-Policy` when there is
  /// one (a comma in it escaped for the pipe), and any origin allowed for a "cors" request.
  private func resource(at place: Place, policy: String?) throws -> WebURL {
    var pipes = ["header(Access-Control-Allow-Origin,*)"]
    if let policy {
      let escaped = policy.replacing(",", with: "\\,")
      pipes.append("header(Cross-Origin-Resource-Policy,\(escaped))")
    }
    let path = "/fetch/api/resources/top.txt?pipe=" + pipes.joined(separator: "|")
    switch place {
    case .otherSite:
      return try server.url("http", host: try #require(server.alternateHosts["alt"]), path: path)
    case .sameOrigin: return try server.url("http", path: path)
    case .sameSite: return try server.url("http", subdomain: "www", path: path)
    case .sameSiteOverHTTPS: return try server.url("https", subdomain: "www", path: path)
    }
  }

  private func fetch(
    _ url: WebURL,
    mode: RequestMode = .noCORS,
    embedderPolicy: EmbedderPolicyValue? = nil
  ) async throws -> Response {
    var request = Request(url: url)
    request.mode = mode
    if let embedderPolicy {
      var client = RequestClient(creationURL: page)
      client.embedderPolicy = embedderPolicy
      request.client = client
    } else {
      request.origin = .origin(page.origin)
    }
    return await Fetcher(network: try server.network()).fetch(request)
  }

  /// Whether the check, and nothing else, refuses the response: a refused response is told
  /// from a server that could not be reached.
  private func isBlocked(
    at place: Place, policy: String?, embedderPolicy: EmbedderPolicyValue? = nil
  ) async throws -> Bool {
    let url = try resource(at: place, policy: policy)
    let response = try await fetch(url, embedderPolicy: embedderPolicy)
    guard let error = response.networkError else { return false }
    #expect(error.kind == .blocked, "\(error.message)")
    return true
  }

  @Test func sameOriginBlocksAnotherOrigin() async throws {
    #expect(try await isBlocked(at: .otherSite, policy: "same-origin"))
    #expect(try await !isBlocked(at: .sameOrigin, policy: "same-origin"))
  }

  @Test func sameSiteAllowsTheSiteButNotHTTPSForAnHTTPPage() async throws {
    #expect(try await !isBlocked(at: .sameSite, policy: "same-site"))
    #expect(try await isBlocked(at: .sameSiteOverHTTPS, policy: "same-site"))
    #expect(try await isBlocked(at: .otherSite, policy: "same-site"))
  }

  @Test(arguments: ["cross-origin", "Same-Origin", "same-origin, same-origin", "same"])
  func otherValuesAllow(policy: String) async throws {
    #expect(try await !isBlocked(at: .otherSite, policy: policy))
  }

  @Test func onlyOpaqueResponsesAreChecked() async throws {
    let url = try resource(at: .otherSite, policy: "same-origin")
    #expect(try await fetch(url, mode: .cors).status == 200)
  }

  @Test func requireCORPBlocksAResponseWithoutAPolicy() async throws {
    #expect(try await !isBlocked(at: .otherSite, policy: nil, embedderPolicy: .unsafeNone))
    #expect(try await isBlocked(at: .otherSite, policy: nil, embedderPolicy: .requireCORP))
    #expect(
      try await !isBlocked(at: .otherSite, policy: "cross-origin", embedderPolicy: .requireCORP))
  }

  @Test func credentiallessBlocksOnlyAResponseToARequestWithCredentials() async throws {
    #expect(try await !isBlocked(at: .otherSite, policy: nil, embedderPolicy: .credentialless))
  }
}
