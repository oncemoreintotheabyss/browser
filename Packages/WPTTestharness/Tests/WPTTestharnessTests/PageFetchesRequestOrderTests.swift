import ScriptEngineInterface
import Testing

@testable import WPTTestharness

/// Fetches whose answers the page gets in the order it asked for them, whichever comes first
/// from the network: popup windows' navigations, so a page that counts its popups' messages
/// sees them in the same order on every run.
@MainActor
@Suite struct PageFetchesRequestOrderTests {
  private func request(_ name: String) -> ResourceRequest {
    ResourceRequest(url: "https://example.org/\(name)")
  }

  @Test func aLaterRequestsAnswerWaitsForTheEarlierOnes() async {
    let fetcher = HeldFetcher()
    let fetches = PageFetches(fetcher: fetcher)
    var delivered: [String] = []
    for name in ["first", "second"] {
      fetches.fetchInRequestOrder(request(name)) { _ in delivered.append(name) }
    }

    fetcher.answer(1)
    #expect(!fetches.hasAnswer)
    #expect(fetches.isBusy)
    fetcher.answer(0)
    await fetches.deliverNext()
    await fetches.deliverNext()

    #expect(delivered == ["first", "second"])
    #expect(!fetches.isBusy)
  }

  @Test func otherFetchesAreNotHeldBehindThem() async {
    let fetcher = HeldFetcher()
    let fetches = PageFetches(fetcher: fetcher)
    var delivered: [String] = []
    fetches.fetchInRequestOrder(request("popup")) { _ in delivered.append("popup") }
    fetches.fetch(request("script")) { _ in delivered.append("script") }

    fetcher.answer(1)
    await fetches.deliverNext()

    #expect(delivered == ["script"])
    #expect(fetches.isBusy)
  }
}
