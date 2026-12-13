import Foundation
import Testing

@testable import Fetch

/// `fetch/nosniff/parsing-nosniff.window.js` at commit 81d7e265a21b36ca4e752e6359d2024d8fffba78,
/// over its data, `resources/x-content-type-options.json`. Each case loads `nosniff.py`, a
/// script of type `x/x` with the input as header lines, as a classic `<script>` does: mode
/// "no-cors", destination "script". With `nosniff` determined, the script is blocked (a
/// network error); without it, it loads.
@Suite struct WPTNosniffTests {
  private struct Case: Decodable {
    var input: String
    var nosniff: Bool
  }

  @Test func parsingNosniff() async throws {
    let data = try Fixtures.wptData("fetch/nosniff/resources/x-content-type-options.json")
    let cases = try JSONDecoder().decode([Case].self, from: data)
    var outcomes = [(name: "Loading JSON…", passed: true)]
    for testCase in cases {
      let page = WPTPage("/fetch/nosniff/parsing-nosniff.html")
      let input = Self.encodeURIComponent(testCase.input)
      var request = try #require(
        page.request("resources/nosniff.py?nosniff=" + input, mode: .noCORS))
      request.destination = .script
      request.credentialsMode = .include
      let response = await page.fetch(request)
      outcomes.append((input, response.isNetworkError == testCase.nosniff))
    }
    try Ratchet(upstreamPath: "wpt/fetch/nosniff/parsing-nosniff.window.js").check(outcomes)
  }

  /// JavaScript's `encodeURIComponent` for ASCII: `%XX` for every byte but letters, digits,
  /// and `-_.!~*'()`.
  static func encodeURIComponent(_ text: String) -> String {
    let unreserved = CharacterSet(
      charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.!~*'()")
    return text.addingPercentEncoding(withAllowedCharacters: unreserved) ?? text
  }
}
