import Foundation
import Testing

@testable import Cookies

/// The http-state cookie-date examples, `tests/data/dates/examples.json` and
/// `bsd-examples.json`: each `test` string parsed as an `Expires` value, against the `expected`
/// date in IMF-fixdate form, or `null` when it must fail to parse.
struct HTTPStateDateTests {
  private struct Example: Decodable {
    var test: String
    var expected: String?
  }

  @Test(arguments: ["examples.json", "bsd-examples.json"])
  func dates(file: String) throws {
    let data = try Data(contentsOf: Suite.url("http-state/tests/data/dates/\(file)"))
    let decoder = JSONDecoder()
    decoder.allowsJSON5 = true
    let examples = try decoder.decode([Example].self, from: data)
    let outcomes = examples.map { example in
      let parsed = CookieDate(parsing: Array(example.test.utf8)).map { format($0.date) }
      return Outcome(name: Suite.escaped(example.test), passed: parsed == example.expected)
    }

    try Ratchet(name: "http-state dates", suite: "http-state", path: "tests/data/dates/\(file)")
      .check(outcomes)
  }

  private func format(_ date: Date) -> String {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.timeZone = .gmt
    formatter.dateFormat = "EEE, dd MMM yyyy HH:mm:ss 'GMT'"
    return formatter.string(from: date)
  }
}
