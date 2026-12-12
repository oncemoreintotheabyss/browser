import Testing
import WebURL

@testable import Fetch

/// Main fetch step 14's CORS-exposed header-name list, from `Access-Control-Expose-Headers`,
/// and the CORS filtered response it shapes.
@Suite struct CORSExposedHeadersTests {
  static func finished(
    _ headers: [(String, String)],
    credentials: CredentialsMode = .sameOrigin
  ) -> Response {
    var request = CORSCheckTests.request(credentials: credentials)
    request.responseTainting = .cors
    return Fetcher.finish(CORSCheckTests.response(headers), for: request)
  }

  @Test func listedNamesAreExposed() {
    let response = Self.finished([
      ("Access-Control-Expose-Headers", "X-One, x-two"), ("X-One", "1"), ("X-Two", "2"),
      ("X-Three", "3"),
    ])
    #expect(response.type == .cors)
    #expect(response.corsExposedHeaderNames == ["X-One", "x-two"])
    #expect(response.headerList.get("X-One") == "1")
    #expect(response.headerList.get("X-Two") == "2")
    #expect(!response.headerList.contains("X-Three"))
  }

  @Test func forbiddenNamesStayHiddenWhenListed() {
    let response = Self.finished([
      ("Access-Control-Expose-Headers", "Set-Cookie"), ("Set-Cookie", "a=b"),
    ])
    #expect(!response.headerList.contains("Set-Cookie"))
  }

  @Test func aWildcardWithoutCredentialsExposesEveryName() {
    let response = Self.finished([
      ("Access-Control-Expose-Headers", "*"), ("Test", "X"), ("test", "Y"), ("Set-Cookie", "a"),
    ])
    #expect(
      response.corsExposedHeaderNames == ["Access-Control-Expose-Headers", "Test", "Set-Cookie"])
    #expect(response.headerList.get("Test") == "X, Y")
    #expect(!response.headerList.contains("Set-Cookie"))
  }

  @Test func aWildcardWithCredentialsIsOnlyTheNameStar() {
    let response = Self.finished(
      [("Access-Control-Expose-Headers", "*"), ("Test", "X"), ("*", "whoa")],
      credentials: .include)
    #expect(response.corsExposedHeaderNames == ["*"])
    #expect(!response.headerList.contains("Test"))
    #expect(response.headerList.get("*") == "whoa")
  }

  @Test func aValueThatDoesNotParseExposesNothing() {
    let response = Self.finished([
      ("Access-Control-Expose-Headers", "X-One, not a token"), ("X-One", "1"),
    ])
    #expect(response.corsExposedHeaderNames.isEmpty)
    #expect(!response.headerList.contains("X-One"))
  }

  @Test func valuesOfEveryHeaderLineAddUpAndEmptyElementsAreSkipped() {
    let list: HeaderList = [
      ("Access-Control-Expose-Headers", "a,,b ,"), ("access-control-expose-headers", "c"),
    ]
    #expect(list.extractTokens("Access-Control-Expose-Headers") == .values(["a", "b", "c"]))
    #expect(list.extractTokens("X") == .absent)
    let bad: HeaderList = [("X", "a, b c")]
    #expect(bad.extractTokens("X") == .failure)
  }
}
