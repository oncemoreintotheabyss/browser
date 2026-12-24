import Testing
import WebURL

@testable import Fetch
@testable import FetchTestSupport

/// The cross-origin resource policy check
/// (https://fetch.spec.whatwg.org/#cross-origin-resource-policy-check) on "no-cors" responses,
/// against the fixture `top.txt` with a `Cross-Origin-Resource-Policy` header added by a pipe.
@Suite struct CrossOriginResourcePolicyTests {
  static let page = WebURL("http://page.test/index.html")!

  /// `top.txt` on `origin`, with `policy` as its `Cross-Origin-Resource-Policy` (a comma in it
  /// escaped for the pipe), and any origin allowed for a "cors" request.
  static func resource(_ origin: String, policy: String) -> String {
    let escaped = policy.replacing(",", with: "\\,")
    return origin + "/top.txt?pipe=header(Cross-Origin-Resource-Policy,\(escaped))"
      + "|header(Access-Control-Allow-Origin,*)"
  }

  static func fetch(
    _ url: String,
    mode: RequestMode = .noCORS,
    embedderPolicy: EmbedderPolicyValue? = nil
  ) async -> Response {
    var request = Request(url: WebURL(url)!)
    request.mode = mode
    if let embedderPolicy {
      var client = RequestClient(creationURL: page)
      client.embedderPolicy = embedderPolicy
      request.client = client
    } else {
      request.origin = .origin(page.origin)
    }
    return await Fetcher(network: FixtureNetwork()).fetch(request)
  }

  @Test func sameOriginBlocksAnotherOrigin() async {
    let other = Self.resource("http://other.test", policy: "same-origin")
    let same = Self.resource("http://page.test", policy: "same-origin")
    #expect(await Self.fetch(other).isNetworkError)
    #expect(await !Self.fetch(same).isNetworkError)
  }

  @Test func sameSiteAllowsTheSiteButNotHTTPSForAnHTTPPage() async {
    let site = Self.resource("http://www.page.test", policy: "same-site")
    let secure = Self.resource("https://www.page.test", policy: "same-site")
    let other = Self.resource("http://other.test", policy: "same-site")
    #expect(await !Self.fetch(site).isNetworkError)
    #expect(await Self.fetch(secure).isNetworkError)
    #expect(await Self.fetch(other).isNetworkError)
  }

  @Test func otherValuesAllow() async {
    for value in ["cross-origin", "Same-Origin", "same-origin, same-origin", "same"] {
      #expect(await !Self.fetch(Self.resource("http://other.test", policy: value)).isNetworkError)
    }
  }

  @Test func onlyOpaqueResponsesAreChecked() async {
    let url = Self.resource("http://other.test", policy: "same-origin")
    let response = await Self.fetch(url, mode: .cors)
    #expect(response.status == 200)
  }

  @Test func requireCORPBlocksAResponseWithoutAPolicy() async {
    let none = Self.resource("http://other.test", policy: "")
    let crossOrigin = Self.resource("http://other.test", policy: "cross-origin")
    #expect(await !Self.fetch(none, embedderPolicy: .unsafeNone).isNetworkError)
    #expect(await Self.fetch(none, embedderPolicy: .requireCORP).isNetworkError)
    #expect(await !Self.fetch(crossOrigin, embedderPolicy: .requireCORP).isNetworkError)
  }

  @Test func credentiallessBlocksOnlyAResponseToARequestWithCredentials() async {
    let none = Self.resource("http://other.test", policy: "")
    #expect(await !Self.fetch(none, embedderPolicy: .credentialless).isNetworkError)
  }
}
