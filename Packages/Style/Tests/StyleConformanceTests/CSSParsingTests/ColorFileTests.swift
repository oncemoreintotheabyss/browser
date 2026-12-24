import CSSParser
import ConformanceRunner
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
  static let suite = ConformanceRatchet.folders.suites.appending(path: "css-parsing-tests")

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
  func colorFile(name: String) async throws {
    let ratchet = Ratchet(
      row: ReportRow(
        name: "css-parsing-tests color", area: .css, suite: "css-parsing-tests", path: name,
        spec: "css-color-4"),
      folders: ConformanceRatchet.folders)
    let adapter = ColorPairFile(file: Self.suite.appending(path: name))
    try await ratchet.run(adapter) { testCase in
      let actual = Self.serialization(of: testCase.input.input)
      guard Self.accepts(testCase.input.expected, actual) else {
        return .fail(expected: "\(testCase.input.expected)", actual: actual ?? "invalid")
      }
      return .pass
    }
  }

  /// Parsed with a light color scheme, so that `light-dark()` is known: the
  /// files expect it to serialize as one of its two colors.
  private static func serialization(of input: String) -> String? {
    var parser = CSSSyntaxParser(input)
    return parser.parseComponentValue().flatMap {
      ColorSerialization.serialization(of: $0, colorScheme: .light)
    }
  }

  /// Whether `actual` is what the file expects: the string, or one of the
  /// strings of a list of strings, and otherwise nothing (`null`, and the
  /// `[null, null]` of an invalid `light-dark()`).
  private static func accepts(_ expected: JSONValue, _ actual: String?) -> Bool {
    if case .string(let text) = expected {
      return actual.map { sameSerialization($0, text) } ?? false
    }
    if let texts = strings(expected) {
      return actual.map { text in texts.contains { sameSerialization(text, $0) } } ?? false
    }
    return actual == nil
  }

  /// The strings of a list holding only strings.
  private static func strings(_ value: JSONValue) -> [String]? {
    guard case .array(let items) = value else { return nil }
    let texts = items.compactMap { item -> String? in
      guard case .string(let text) = item else { return nil }
      return text
    }
    return texts.count == items.count ? texts : nil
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
}
