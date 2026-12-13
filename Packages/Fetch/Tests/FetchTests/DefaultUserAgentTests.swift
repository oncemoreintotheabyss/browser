import Testing

@testable import Fetch

@Suite struct DefaultUserAgentTests {
  @Test func freezesThePlatformTokenAndAddsAMajorBrowsersTokens() {
    #if os(macOS)
      let platform = "Macintosh; Intel Mac OS X 10_15_7"
    #else
      let platform = "iPhone; CPU iPhone OS 27_3 like Mac OS X"
    #endif
    let expected =
      "Mozilla/5.0 (\(platform)) Abyss/0.1 AppleWebKit/537.36 (KHTML, like Gecko) Chrome/159.0.0.0 Safari/537.36"
    #expect(Fetcher.defaultUserAgent == expected)
  }
}
