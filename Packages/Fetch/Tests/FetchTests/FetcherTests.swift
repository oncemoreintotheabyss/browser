import Testing
import WebURL

@testable import Fetch
@testable import FetchTestSupport

@Suite struct FetcherTests {
  static func web(_ name: String) -> WebURL { WebURL("https://fixture.test/\(name)")! }

  static func fetch(_ request: Request, network: FixtureNetwork = FixtureNetwork()) async
    -> Response
  {
    await Fetcher(network: network).fetch(request)
  }

  @Test func aboutBlankIsAnEmptyHTMLDocument() async throws {
    let response = await Self.fetch(.navigation(to: WebURL("about:blank")!))
    #expect(response.status == 200)
    #expect(response.contentType == "text/html;charset=utf-8")
    #expect(try await response.body?.allBytes() == [])
    let other = await Self.fetch(.navigation(to: WebURL("about:unicorn")!))
    #expect(other.isNetworkError)
  }

  @Test func fileURLsAreReadWithTheirExtensionsType() async throws {
    let url = try #require(WebURL(Fixtures.root.appending(path: "Files/page.html").absoluteString))
    let response = await Self.fetch(.navigation(to: url))
    #expect(response.contentType == "text/html")
    #expect(
      try await response.body?.allBytes() == Array("<!DOCTYPE html>\n<title>Page</title>\n".utf8))
    let missing = await Self.fetch(
      .navigation(to: try #require(WebURL(url.serialized + ".missing"))))
    #expect(missing.networkError?.kind == .fileNotFound)
  }

  @Test func readsChunkedBodiesAndSkipsInterimResponses() async throws {
    let chunked = await Self.fetch(.navigation(to: Self.web("chunked")))
    #expect(try await chunked.body?.allBytes() == Array("Hello, world".utf8))
    let script = await Self.fetch(.navigation(to: Self.web("script")))
    #expect(script.status == 200)
    #expect(script.headerList.get("X-Folded") == "a b")
  }

  @Test func basicFilteredResponsesHideSetCookie() async throws {
    let response = await Self.fetch(.navigation(to: Self.web("script")))
    #expect(response.type == .basic)
    #expect(!response.headerList.contains("Set-Cookie"))
    #expect(response.internalResponse?.headerList.contains("Set-Cookie") == true)
  }

  @Test func noSniffBlocksAStyleSheetOfTheWrongType() async throws {
    var request = Request.navigation(to: Self.web("nosniff-text"))
    request.destination = .style
    let response = await Self.fetch(request)
    #expect(response.networkError?.kind == .blocked)
    request.destination = .script
    #expect(await Self.fetch(request).isNetworkError)
    request.destination = .image
    #expect(await !Self.fetch(request).isNetworkError)
  }

  @Test func aScriptOfAnImageAudioVideoOrCSVTypeIsBlocked() async throws {
    for name in ["image-gif", "text-csv"] {
      var request = Request.navigation(to: Self.web(name))
      request.destination = .script
      #expect(await Self.fetch(request).networkError?.kind == .blocked)
      request.destination = .image
      #expect(await !Self.fetch(request).isNetworkError)
    }
    var request = Request.navigation(to: Self.web("top.txt"))
    request.destination = .worker
    #expect(await !Self.fetch(request).isNetworkError, "text/plain is not blocked by its type")
  }

  @Test func sendsAcceptRefererAndUserAgent() async throws {
    let network = FixtureNetwork()
    var request = Request.navigation(to: Self.web("moved"), referrer: .url(Self.web("from?q#f")))
    request.referrerPolicy = .unsafeURL
    let response = await Self.fetch(request, network: network)
    let first = try #require(network.requests.first)
    #expect(first.headerList.get("Accept")?.hasPrefix("text/html,") == true)
    #expect(first.headerList.get("Referer") == "https://fixture.test/from?q")
    #expect(first.headerList.get("User-Agent")?.hasPrefix("Mozilla/5.0 (") == true)
    // The redirect's `Referrer-Policy: no-referrer` applies to the next request.
    #expect(network.requests.last?.headerList.contains("Referer") == false)
    #expect(response.urlList == [Self.web("moved"), Self.web("chunked")])
  }

  @Test func fetchingARequestInPlaceLeavesItsReferrerAndURLListAsFetchLeftThem() async {
    var direct = Request.navigation(to: Self.web("chunked"), referrer: .url(Self.web("from?q#f")))
    direct.referrerPolicy = .unsafeURL
    var redirected = direct
    redirected.urlList = [Self.web("moved")]

    _ = await Fetcher(network: FixtureNetwork()).fetch(updating: &direct)
    _ = await Fetcher(network: FixtureNetwork()).fetch(updating: &redirected)

    #expect(direct.referrer == .url(Self.web("from?q")))
    // The redirect's `Referrer-Policy: no-referrer` leaves the request without one.
    #expect(redirected.referrer == .noReferrer)
    #expect(redirected.urlList == [Self.web("moved"), Self.web("chunked")])
  }

  @Test func blocksBadPortsAndLocalOnlyRequests() async throws {
    let blocked = await Self.fetch(.navigation(to: WebURL("http://fixture.test:6667/")!))
    #expect(blocked.networkError?.kind == .blocked)
    var request = Request.navigation(to: Self.web("chunked"))
    request.isLocalURLsOnly = true
    #expect(await Self.fetch(request).isNetworkError)
  }

  @Test func aNetworkFailureKeepsItsKind() async throws {
    let response = await Self.fetch(.navigation(to: Self.web("no-such-fixture")))
    #expect(response.networkError?.kind == .other)
  }

  @Test func writesHTTP1Requests() {
    var request = Request(url: WebURL("http://example.test:8080/a/b?c=d#e")!)
    request.headerList.append(name: "Accept", value: "*/*")
    let text = String(decoding: HTTP1Request.bytes(for: request), as: UTF8.self)
    let expected = [
      "GET /a/b?c=d HTTP/1.1", "Host: example.test:8080", "Connection: keep-alive",
      "Accept: */*", "Accept-Encoding: identity", "", "",
    ]
    #expect(text == expected.joined(separator: "\r\n"))
  }

  /// A request with a `Connection` of its own, as a WebSocket handshake has, keeps only that.
  @Test func anHTTP1RequestsOwnConnectionHeaderStands() {
    var request = Request(url: WebURL("http://example.test/")!)
    request.headerList.append(name: "Connection", value: "Upgrade")
    let text = String(decoding: HTTP1Request.bytes(for: request), as: UTF8.self)
    let expected = [
      "GET / HTTP/1.1", "Host: example.test", "Connection: Upgrade",
      "Accept-Encoding: identity", "", "",
    ]
    #expect(text == expected.joined(separator: "\r\n"))
  }

  /// Headers of one name go out as one line, under the first one's name, where the first one
  /// was; `Set-Cookie` is combined too, since sort and combine only keeps it apart for responses.
  @Test func writesHTTP1RequestHeadersOfOneNameAsOneLine() {
    var request = Request(url: WebURL("http://example.test/")!)
    request.headerList = HeaderList([
      Header(name: "THIS-is-A-test", value: "1"), Header(name: "Accept", value: "*/*"),
      Header(name: "THIS-IS-A-TEST", value: "2"), Header(name: "Set-Cookie", value: "a"),
      Header(name: "set-cookie", value: "b"),
    ])
    let text = String(decoding: HTTP1Request.bytes(for: request), as: UTF8.self)
    let expected = [
      "GET / HTTP/1.1", "Host: example.test", "Connection: keep-alive", "THIS-is-A-test: 1, 2",
      "Accept: */*", "Set-Cookie: a, b", "Accept-Encoding: identity", "", "",
    ]
    #expect(text == expected.joined(separator: "\r\n"))
  }

  /// The HTTP/2 and HTTP/3 field list carries one field per name too.
  @Test func writesHTTP2RequestFieldsOfOneNameAsOneField() {
    var request = Request(url: WebURL("https://example.test/")!)
    request.headerList = HeaderList([
      Header(name: "THIS-is-A-test", value: "1"), Header(name: "Accept", value: "*/*"),
      Header(name: "THIS-IS-A-TEST", value: "2"),
    ])
    let fields = HTTP2RequestHead.fields(for: request).map {
      String(decoding: $0.name, as: UTF8.self) + ": " + String(decoding: $0.value, as: UTF8.self)
    }
    let expected = [
      ":method: GET", ":scheme: https", ":authority: example.test", ":path: /",
      "this-is-a-test: 1, 2", "accept: */*", "accept-encoding: identity",
    ]
    #expect(fields == expected)
  }
}
