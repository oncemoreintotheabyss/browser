import Testing
import WebURL

@testable import Fetch
@testable import FetchTestSupport

@Suite struct AcceptLanguageTests {
  static let url = WebURL("https://fixture.test/script")!

  static func sent(acceptLanguage: String?, set value: String? = nil) async -> String? {
    let network = FixtureNetwork()
    var request = Request.navigation(to: url)
    if let value { request.headerList.append(name: "Accept-Language", value: value) }
    _ = await Fetcher(network: network, acceptLanguage: acceptLanguage).fetch(request)
    return network.requests.last?.headerList.get("Accept-Language")
  }

  @Test func theFetcherSendsItsValueWhenTheRequestHasNone() async {
    #expect(await Self.sent(acceptLanguage: "fr-CA,fr;q=0.9") == "fr-CA,fr;q=0.9")
  }

  @Test func aRequestsOwnValueIsKept() async {
    #expect(await Self.sent(acceptLanguage: "fr-CA", set: "bzh") == "bzh")
  }

  @Test func nilSendsNone() async {
    #expect(await Self.sent(acceptLanguage: nil) == nil)
  }

  @Test func theValueListsLanguagesInOrderWithFallingWeights() {
    #expect(AcceptLanguage.value(for: ["en-US"]) == "en-US")
    #expect(AcceptLanguage.value(for: ["en-US", "fr-CA", "de"]) == "en-US,fr-CA;q=0.9,de;q=0.8")
  }

  @Test func weightsStopFallingAtOneTenth() {
    let languages = (1...12).map { "x\($0)" }
    let value = AcceptLanguage.value(for: languages)
    #expect(value.hasSuffix("x10;q=0.1,x11;q=0.1,x12;q=0.1"))
  }

  @Test func noLanguagesIsEnglish() {
    #expect(AcceptLanguage.value(for: []) == "en")
  }
}
