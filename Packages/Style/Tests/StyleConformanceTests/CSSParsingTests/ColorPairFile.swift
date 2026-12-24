import ConformanceRunner
import Foundation

/// One case of a css-parsing-tests color file: an input, and what it
/// serializes to, a list of what it may serialize to, or `null` when it is
/// not a `<color>`.
struct ColorPair: Decodable {
  var input: String
  var expected: JSONValue
}

/// The adapter for css-parsing-tests' `color_*.json` files: a flat list of
/// pairs, an input and its expected serialization. Each case is named by its
/// input as a JSON string, so that every case has a name that fits on one
/// line of an expected-failure list, the empty input too.
///
/// An erratum's `corrected` is the whole pair as it should read:
/// `{"input": "...", "expected": "..."}`.
struct ColorPairFile: SuiteAdapter {
  var file: URL

  func cases() throws -> [TestCase<ColorPair>] {
    let data = try Data(contentsOf: file)
    let items = try JSONDecoder().decode([JSONValue].self, from: data)
    return try stride(from: 0, to: items.count - 1, by: 2).map { index in
      guard case .string(let input) = items[index] else {
        throw ColorPairFileError.inputIsNotAString(index)
      }
      let pair = ColorPair(input: input, expected: items[index + 1])
      return TestCase(id: Self.caseName(input), input: pair)
    }
  }

  func corrected(_ testCase: TestCase<ColorPair>, by erratum: Erratum) throws -> TestCase<
    ColorPair
  >? {
    try erratum.corrected(as: ColorPair.self).map { TestCase(id: testCase.id, input: $0) }
  }

  private static func caseName(_ input: String) -> String {
    let data = try? JSONSerialization.data(
      withJSONObject: input, options: [.fragmentsAllowed, .withoutEscapingSlashes])
    return data.map { String(decoding: $0, as: UTF8.self) } ?? input
  }
}

enum ColorPairFileError: Error {
  case inputIsNotAString(Int)
}
