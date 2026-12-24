import Foundation
import Testing

@testable import Fetch
@testable import FetchTestSupport

/// `fetch/content-length/parsing.window.js` at commit 81d7e265a21b36ca4e752e6359d2024d8fffba78,
/// over its data, `resources/content-lengths.json`. For each input, `resources/content-length.py`
/// writes a response by hand with the input as its header lines and a 42-byte body, then closes
/// the connection; the response goes through the HTTP/1.1 parser the real network uses. A
/// `null` output means `fetch()` rejects; otherwise it is the length of the text read.
@Suite struct WPTContentLengthTests {
  private struct Case: Decodable {
    var input: String
    var output: Int?
  }

  static let body = "Fact: this is really forty-two bytes long."

  @Test func parsing() throws {
    let data = try Fixtures.wptData("fetch/content-length/resources/content-lengths.json")
    var outcomes: [(name: String, passed: Bool)] = []
    for testCase in try JSONDecoder().decode([Case].self, from: data) {
      let feed = HTTP1Feed.parse(Self.response(lengthLines: testCase.input))
      let length = feed.failure == nil ? String(decoding: feed.body, as: UTF8.self).count : nil
      let expected = testCase.output.map(String.init) ?? "network error"
      let name = "Input: \(Self.formatted(testCase.input)). Expected: \(expected)."
      outcomes.append((Ratchet.escaped(name), length == testCase.output))
    }
    try Ratchet(upstreamPath: "wpt/fetch/content-length/parsing.window.js").check(outcomes)
  }

  /// What `content-length.py` writes.
  static func response(lengthLines: String) -> [UInt8] {
    let head =
      "HTTP/1.1 200 OK\r\nContent-Type: text/plain;charset=UTF-8\r\nConnection: close\r\n"
      + lengthLines + "\r\n\r\n"
    return Array((head + body).utf8)
  }

  /// testharness.js's `format_value` for a string: in double quotes, with `"` and `\`
  /// escaped and control characters written as escapes.
  static func formatted(_ text: String) -> String {
    var output = "\""
    for scalar in text.unicodeScalars {
      switch scalar {
      case "\"": output += "\\\""
      case "\\": output += "\\\\"
      case "\n": output += "\\n"
      case "\r": output += "\\r"
      case "\t": output += "\\t"
      default: output.unicodeScalars.append(scalar)
      }
    }
    return output + "\""
  }
}
