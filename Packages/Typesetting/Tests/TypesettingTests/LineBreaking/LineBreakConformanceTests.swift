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

  /// How many cases may fail. Every case passes with ICU's Unicode 17.0
  /// data; this number may only go down.
  static let allowedFailures = 0

  @Test func lineBreakTest() throws {
    let path = "ucd/auxiliary/LineBreakTest.txt"
    let file = try UnicodeConformanceFile(path: path)
    let cases = file.lines.map(Case.init)
    try #require(cases.count > 19_000, "Suites/ucd is missing or short: run script/bootstrap")

    let failed = cases.filter { !$0.passes }
    try ConformanceResult(
      name: "Unicode line breaking",
      area: .text,
      suite: "ucd",
      path: path,
      passing: cases.count - failed.count,
      total: cases.count,
      upstreamTotal: cases.count,
      expectedFailures: Self.allowedFailures
    ).write()
    let version = UnicodeConformanceFile.fetchedVersion
    print("LineBreakTest \(version): \(cases.count - failed.count) of \(cases.count) pass")
    for failure in failed.prefix(20) {
      print("  fails: \(failure.description)")
    }
    if UnicodeConformanceFile.matchesSystemVersion {
      #expect(failed.count <= Self.allowedFailures)
    } else {
      // Another Unicode version's character classes: a few cases differ.
      #expect(Double(failed.count) / Double(cases.count) < 0.01)
    }
  }
}
