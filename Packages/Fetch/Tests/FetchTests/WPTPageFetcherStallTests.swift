import Testing

@testable import Fetch
@testable import WPTPageFetching

/// A test page's request goes out once more when its body stalled, and only then (#1886).
@Suite struct WPTPageFetcherStallTests {
  @Test func aBodyThatTimedOutStalled() {
    #expect(WPTPageFetcher.isStall(NetworkError(.timedOut, "no response within 10 seconds")))
  }

  @Test func aBodyCutShortDidNotStall() {
    let error = NetworkError(.connectionLost, "the connection closed inside a chunked body")
    #expect(!WPTPageFetcher.isStall(error))
  }
}
