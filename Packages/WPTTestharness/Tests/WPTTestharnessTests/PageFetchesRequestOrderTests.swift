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

  /// The first of three frames has not answered by the frame limit, so the others go ahead, in
  /// their own order, and later ones are not held for it either; its own answer, when it comes
  /// after all, still loads.
  @Test func aFrameThatDoesNotAnswerHoldsTheOthersOnlyForAWhile() async {
    let fetcher = HeldFetcher()
    let fetches = PageFetches(fetcher: fetcher, frameLimit: .milliseconds(20))
    var delivered: [String] = []
    for name in ["slow", "second", "third"] {
      fetches.fetchInRequestOrder(request(name)) { _ in delivered.append(name) }
    }

    fetcher.answer(2)
    fetcher.answer(1)
    #expect(!fetches.hasAnswer)
    await fetches.deliverNext()
    await fetches.deliverNext()
    #expect(delivered == ["second", "third"])

    fetches.fetchInRequestOrder(request("later")) { _ in delivered.append("later") }
    fetcher.answer(3)
    #expect(fetches.hasAnswer)
    fetcher.answer(0)
    await fetches.deliverNext()
    await fetches.deliverNext()
    #expect(delivered == ["second", "third", "later", "slow"])
    #expect(!fetches.isBusy)
  }

  @Test func aPopupAndAFrameDoNotHoldEachOther() async {
    let fetcher = HeldFetcher()
    let fetches = PageFetches(fetcher: fetcher)
    var delivered: [String] = []
    for destination in ["document", "iframe", "document"] {
      let navigation = ResourceRequest(
        url: "https://example.org/\(destination)", destination: destination)
      fetches.fetchInRequestOrder(navigation) { _ in delivered.append(destination) }
    }

    fetcher.answer(1)
    await fetches.deliverNext()

    #expect(delivered == ["iframe"])
  }
}
