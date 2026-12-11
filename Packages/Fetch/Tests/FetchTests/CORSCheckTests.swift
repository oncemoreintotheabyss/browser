import Testing
import WebURL

@testable import Fetch

/// The CORS check (https://fetch.spec.whatwg.org/#cors-check) and the cross-origin requests
/// in "cors" mode that it lets through without a CORS-preflight fetch.
@Suite struct CORSCheckTests {
  static let page = WebURL("http://page.test/index.html")!

  static func request(credentials: CredentialsMode = .sameOrigin) -> Request {
    var request = Request(url: WebURL("http://fixture.test/cors-top.txt")!)
    request.origin = .origin(page.origin)
    request.mode = .cors
    request.credentialsMode = credentials
    return request
  }

  static func response(_ headers: [(String, String)]) -> Response {
    var headerList = HeaderList()
    for (name, value) in headers { headerList.append(name: name, value: value) }
    return Response(headerList: headerList)
  }

  @Test func failsWithoutAccessControlAllowOrigin() {
    #expect(!Fetcher.passesCORSCheck(Self.request(), Self.response([])))
  }

  @Test func passesAWildcardWithoutCredentials() {
    let response = Self.response([("Access-Control-Allow-Origin", "*")])
    #expect(Fetcher.passesCORSCheck(Self.request(), response))
    #expect(!Fetcher.passesCORSCheck(Self.request(credentials: .include), response))
  }

  @Test func passesTheRequestsOwnOrigin() {
    let response = Self.response([("Access-Control-Allow-Origin", "http://page.test")])
    #expect(Fetcher.passesCORSCheck(Self.request(), response))
    let other = Self.response([("Access-Control-Allow-Origin", "http://other.test")])
    #expect(!Fetcher.passesCORSCheck(Self.request(), other))
  }

  @Test func failsTwoValues() {
    let response = Self.response([
      ("Access-Control-Allow-Origin", "http://page.test"), ("Access-Control-Allow-Origin", "*"),
    ])
    #expect(!Fetcher.passesCORSCheck(Self.request(), response))
  }

  @Test func needsAllowCredentialsTrueWithCredentials() {
    let origin = ("Access-Control-Allow-Origin", "http://page.test")
    let request = Self.request(credentials: .include)
    #expect(!Fetcher.passesCORSCheck(request, Self.response([origin])))
    let allowed = Self.response([origin, ("Access-Control-Allow-Credentials", "true")])
    #expect(Fetcher.passesCORSCheck(request, allowed))
    let wrongCase = Self.response([origin, ("Access-Control-Allow-Credentials", "True")])
    #expect(!Fetcher.passesCORSCheck(request, wrongCase))
  }

  @Test func fetchesAnAllowedCrossOriginRequest() async throws {
    let response = await Fetcher(network: FixtureNetwork()).fetch(Self.request())
    #expect(response.type == .cors)
    #expect(response.status == 200)
    let body = try await response.body?.allBytes() ?? []
    #expect(body.starts(with: Array("top".utf8)))
  }

  @Test func refusesACrossOriginResponseThatDoesNotAllowIt() async {
    var request = Self.request()
    request.urlList = [WebURL("http://fixture.test/top.txt")!]
    let network = FixtureNetwork()
    let response = await Fetcher(network: network).fetch(request)
    #expect(response.isNetworkError)
    #expect(network.requests.first?.headerList.get("Origin") == "http://page.test")
  }

  @Test func stillRefusesARequestThatNeedsAPreflight() async {
    var request = Self.request()
    request.isUnsafeRequest = true
    request.headerList.append(name: "X-Custom", value: "1")
    let network = FixtureNetwork()
    let response = await Fetcher(network: network).fetch(request)
    #expect(response.isNetworkError)
    #expect(network.requests.isEmpty)
  }
}
