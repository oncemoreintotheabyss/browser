import Style
import StyleOutput
import Testing

/// The sample values of CSS Color 4 in `Tests/Fixtures/Colors/spec-samples.txt`:
/// each color must parse to the sRGB color the specification gives for it.
struct ColorSampleTests {
  struct Sample: CustomTestStringConvertible, Sendable {
    var color: String
    var expected: String
    var tolerance: Double

    var testDescription: String { color }
  }

  static func samples() throws -> [Sample] {
    try Fixtures.text("Colors/spec-samples.txt").split(separator: "\n")
      .filter { !$0.hasPrefix("#") }
      .map { line in
        let parts = line.split(separator: " = ").map(String.init)
        return Sample(
          color: parts[0], expected: parts[1],
          tolerance: parts.count > 2 ? Double(parts[2]) ?? 0 : 0.0001)
      }
  }

  @Test(arguments: try samples())
  func sampleParsesToTheSpecificationsColor(sample: Sample) throws {
    let color = try #require(Self.color(sample.color))
    let expected = try #require(Self.color(sample.expected))
    let differences = [
      color.red - expected.red, color.green - expected.green, color.blue - expected.blue,
      color.alpha - expected.alpha,
    ]
    #expect(differences.allSatisfy { abs($0) <= sample.tolerance + 1e-9 }, "\(color) \(expected)")
  }

  /// The color a `color` declaration with `text` computes to.
  static func color(_ text: String) -> AbsoluteColor? {
    let declarations = Stylesheet.declarations(ofStyleAttribute: "color: \(text)")
    guard declarations.count == 1,
      case .specified(.color(.absolute(let color))) = declarations[0].declaration.value
    else { return nil }
    return color
  }
}
