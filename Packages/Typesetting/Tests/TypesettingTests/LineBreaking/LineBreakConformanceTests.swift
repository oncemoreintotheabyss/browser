import Testing

@testable import Typesetting

/// The Unicode Line Breaking Algorithm measured against Unicode's own
/// `LineBreakTest.txt`: where a line may and may not break in about
/// nineteen thousand strings.
@Suite struct LineBreakConformanceTests {
  /// One line of the file: `× 0023 × 0308 ÷ 0020 ÷`.
  struct Case {
    var scalars: [Unicode.Scalar] = []
    /// Whether a break is allowed before each scalar, and at the end.
    var breaks: [Bool] = []

    init(_ line: Substring) {
      for token in line.split(whereSeparator: \.isWhitespace) {
        if token == "÷" {
          breaks.append(true)
        } else if token == "×" {
          breaks.append(false)
        } else if let scalar = UnicodeConformanceFile.scalar(token) {
          scalars.append(scalar)
        }
      }
    }

    var passes: Bool {
      LineBreakAnalysis().opportunities(in: scalars).map { $0 != .prohibited } == breaks
    }

    var description: String {
      scalars.map { String($0.value, radix: 16, uppercase: true) }.joined(separator: " ")
    }
  }

  @Test func lineBreakTest() throws {
    let path = "ucd/auxiliary/LineBreakTest.txt"
    let file = try UnicodeConformanceFile(path: path)
    let cases = file.lines.map(Case.init)
    try #require(cases.count > 19_000, "Suites/ucd is missing or short: run script/bootstrap")

    let passes = cases.map(\.passes)
    try UnicodeRatchet(name: "Unicode line breaking", path: path).check(passes)
    for (testCase, passed) in zip(cases, passes) where !passed {
      print("  fails: \(testCase.description)")
    }
    // Another Unicode version's character classes: a few cases differ.
    #expect(Double(passes.count { !$0 }) / Double(cases.count) < 0.01)
  }
}
