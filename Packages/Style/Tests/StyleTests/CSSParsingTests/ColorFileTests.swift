import CSSParser
import Foundation
import Style
import Testing

/// css-parsing-tests' `color_*.json` files, run from the pinned checkout
/// under the ratchet. Each file is a flat list of pairs: an input, and
/// either `null`, when it is not a `<color>`, or what it serializes to as
/// CSS Color 4 says (section 15), which `ColorSerialization` gives. The
/// input is one component value, as `CSSSyntaxParser.parseComponentValue()`
/// reads it.
///
/// Numbers are compared to within a millionth of their size, since the
/// expected ones are rounded to six decimals and ours come out of the same
/// conversions in another order.
struct ColorFileTests {
  static let suite = Fixtures.packageFolder.appending(path: "Suites/css-parsing-tests")

  static let files = [
    "color_function_4.json",
    "color_functions_5.json",
    "color_hexadecimal_3.json",
    "color_hexadecimal_4.json",
    "color_hsl_3.json",
    "color_hsl_4.json",
    "color_hwb_4.json",
    "color_keywords_3.json",
    "color_keywords_4.json",
    "color_lab_4.json",
    "color_lch_4.json",
    "color_oklab_4.json",
    "color_oklch_4.json",
  ]

  @Test(arguments: files)
  func colorFile(name: String) throws {
    let data = try Data(contentsOf: Self.suite.appending(path: name))
    let items = try #require(try JSONSerialization.jsonObject(with: data) as? [Any])
    var cases: [(name: String, failed: Bool)] = []
    for index in stride(from: 0, to: items.count - 1, by: 2) {
      let input = try #require(items[index] as? String)
      let actual = Self.serialization(of: input)
      let passes = Self.accepts(items[index + 1], actual)
      if !passes, ProcessInfo.processInfo.environment["STYLE_WPT_VERBOSE"] != nil {
        print("\(name): \(input): \(actual ?? "invalid"), not \(items[index + 1])")
      }
      cases.append((Self.caseName(input), !passes))
    }
    let failing = cases.count { $0.failed }
    print("css-parsing-tests/\(name): \(cases.count - failing) / \(cases.count) passing")
    let listFile = Fixtures.packageFolder.appending(
      path: "Tests/ExpectedFailures/css-parsing-tests/\(name).txt")
    let listed = (try? String(contentsOf: listFile, encoding: .utf8)) ?? ""
    try ConformanceResult(
      name: "css-parsing-tests color",
      area: .css,
      suite: "css-parsing-tests",
      path: name,
      passing: cases.count - failing,
      total: cases.count,
      upstreamTotal: cases.count,
      expectedFailures: listed.split(separator: "\n").count
    ).write()
    try ConformanceRatchet.check([name: cases], suite: "css-parsing-tests")
  }

  private static func serialization(of input: String) -> String? {
    var parser = CSSSyntaxParser(input)
    return parser.parseComponentValue().flatMap(ColorSerialization.serialization(of:))
  }

  /// Whether `actual` is what the file expects: nothing for `null`, and
  /// otherwise the string, or one of the strings of a list.
  private static func accepts(_ expected: Any, _ actual: String?) -> Bool {
    switch expected {
    case let text as String: actual.map { sameSerialization($0, text) } ?? false
    case let texts as [String]:
      actual.map { text in texts.contains { sameSerialization(text, $0) } } ?? false
    default: actual == nil
    }
  }

  /// The same text, or the same text but for numbers that differ by at
  /// most a millionth of their size.
  static func sameSerialization(_ actual: String, _ expected: String) -> Bool {
    if actual == expected { return true }
    let actualWords = words(actual)
    let expectedWords = words(expected)
    guard actualWords.count == expectedWords.count else { return false }
    return zip(actualWords, expectedWords).allSatisfy { actual, expected in
      guard actual != expected else { return true }
      guard let first = Double(actual), let second = Double(expected) else { return false }
      return abs(first - second) <= 1e-6 * max(1, abs(second))
    }
  }

  /// The text split at its spaces, commas, parentheses, and slashes, which
  /// are kept as words of their own.
  private static func words(_ text: String) -> [String] {
    var words: [String] = []
    var word = ""
    for character in text {
      guard " ,()/".contains(character) else {
        word.append(character)
        continue
      }
      if !word.isEmpty { words.append(word) }
      word = ""
      words.append(String(character))
    }
    if !word.isEmpty { words.append(word) }
    return words
  }

  /// The input as a JSON string, so that every case has a name that fits
  /// on one line of an expected-failure list, the empty input too.
  private static func caseName(_ input: String) -> String {
    let data = try? JSONSerialization.data(
      withJSONObject: input, options: [.fragmentsAllowed, .withoutEscapingSlashes])
    return data.map { String(decoding: $0, as: UTF8.self) } ?? input
  }
}
