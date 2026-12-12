import Testing
import WebURL

@testable import Fetch

/// The cross-origin resource policy check
/// (https://fetch.spec.whatwg.org/#cross-origin-resource-policy-check) on "no-cors" responses,
/// against `WPTHello`.
@Suite struct CrossOriginResourcePolicyTests {
  static let page = WebURL("http://page.test/index.html")!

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
    #expect(await Self.fetch("http://other.test/hello.py?corp=same-origin").isNetworkError)
    #expect(await !Self.fetch("http://page.test/hello.py?corp=same-origin").isNetworkError)
  }

  @Test func sameSiteAllowsTheSiteButNotHTTPSForAnHTTPPage() async {
    #expect(await !Self.fetch("http://www.page.test/hello.py?corp=same-site").isNetworkError)
    #expect(await Self.fetch("https://www.page.test/hello.py?corp=same-site").isNetworkError)
    #expect(await Self.fetch("http://other.test/hello.py?corp=same-site").isNetworkError)
  }

  @Test func otherValuesAllow() async {
    for value in ["cross-origin", "Same-Origin", "same-origin,%20same-origin", "same"] {
      #expect(await !Self.fetch("http://other.test/hello.py?corp=\(value)").isNetworkError)
    }
  }

  @Test func onlyOpaqueResponsesAreChecked() async {
    let response = await Self.fetch("http://other.test/hello.py?corp=same-origin", mode: .cors)
    #expect(response.status == 200)
  }

  @Test func requireCORPBlocksAResponseWithoutAPolicy() async {
    let url = "http://other.test/hello.py?corp="
    #expect(await !Self.fetch(url, embedderPolicy: .unsafeNone).isNetworkError)
    #expect(await Self.fetch(url, embedderPolicy: .requireCORP).isNetworkError)
    #expect(await !Self.fetch(url + "cross-origin", embedderPolicy: .requireCORP).isNetworkError)
  }

  @Test func credentiallessBlocksOnlyAResponseToARequestWithCredentials() async {
    let url = "http://other.test/hello.py?corp="
    #expect(await !Self.fetch(url, embedderPolicy: .credentialless).isNetworkError)
  }
}
