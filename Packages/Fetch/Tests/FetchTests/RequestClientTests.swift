import Testing
import WebURL

@testable import Fetch
@testable import FetchTestSupport

/// A request's origin, referrer, and referrer policy "client" come from its client: "populate
/// request from client", main fetch step 8, and "determine request's referrer".
@Suite struct RequestClientTests {
  static let page = WebURL("https://fixture.test/page?q=1")!

  static func sent(_ request: Request) async -> Request? {
    let network = FixtureNetwork()
    _ = await Fetcher(network: network).fetch(request)
    return network.requests.first
  }

  static func request(_ url: String, client: RequestClient?) -> Request {
    var request = Request(url: WebURL(url)!)
    request.client = client
    return request
  }

  @Test func theOriginIsTheClients() async throws {
    let request = Self.request(
      "https://fixture.test/chunked", client: RequestClient(creationURL: Self.page))
    let sent = try #require(await Self.sent(request))
    guard case .origin(let origin) = sent.origin else {
      Issue.record("the origin is still \"client\"")
      return
    }
    #expect(origin.serialized == "https://fixture.test")
  }

  @Test func theReferrerIsTheClientsURL() async {
    let request = Self.request(
      "https://fixture.test/chunked", client: RequestClient(creationURL: Self.page))
    #expect(await Self.sent(request)?.headerList.get("Referer") == Self.page.serialized)
  }

  @Test func theReferrerPolicyIsTheClients() async {
    let client = RequestClient(creationURL: Self.page, referrerPolicy: .origin)
    let request = Self.request("https://fixture.test/chunked", client: client)
    #expect(await Self.sent(request)?.headerList.get("Referer") == "https://fixture.test/")
  }

  @Test func withoutAClientThereIsNoReferrer() async {
    let request = Self.request("https://fixture.test/chunked", client: nil)
    #expect(await Self.sent(request)?.headerList.contains("Referer") == false)
  }
}

/// "Determine request's referrer" for a referrer "client" beyond a plain document: srcdoc
/// documents, opaque origins, workers, and local schemes.
///
/// https://w3c.github.io/webappsec-referrer-policy/#determine-requests-referrer
@Suite struct ClientReferrerTests {
  static func referer(_ client: RequestClient) async -> String? {
    var request = Request(url: WebURL("https://fixture.test/chunked")!)
    request.client = client
    request.referrerPolicy = .unsafeURL
    return await RequestClientTests.sent(request)?.headerList.get("Referer")
  }

  @Test func aSrcdocDocumentSendsItsNearestOtherAncestorsURL() async {
    var client = RequestClient(
      creationURL: WebURL("about:srcdoc")!, origin: WebURL("https://fixture.test/")!.origin)
    client.srcdocAncestorURL = WebURL("https://fixture.test/parent?x=1")!
    #expect(await Self.referer(client) == "https://fixture.test/parent?x=1")
  }

  @Test func aDocumentWithAnOpaqueOriginSendsNone() async {
    let client = RequestClient(
      creationURL: WebURL("https://fixture.test/sandboxed")!, origin: .opaque)
    #expect(await Self.referer(client) == nil)
  }

  @Test func aWorkerWithAnOpaqueOriginSendsItsCreationURL() async {
    var client = RequestClient(
      creationURL: WebURL("https://fixture.test/worker.js")!, origin: .opaque)
    client.isWindow = false
    #expect(await Self.referer(client) == "https://fixture.test/worker.js")
  }

  @Test func aBlobURLIsNoReferrer() async {
    let client = RequestClient(
      creationURL: WebURL("blob:https://fixture.test/0b8e4a")!,
      origin: WebURL("https://fixture.test/")!.origin)
    #expect(await Self.referer(client) == nil)
  }
}
