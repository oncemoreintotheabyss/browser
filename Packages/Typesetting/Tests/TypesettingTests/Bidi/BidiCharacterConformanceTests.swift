import Testing

@testable import Typesetting

/// The Unicode Bidirectional Algorithm measured against Unicode's own
/// `BidiCharacterTest.txt`: resolved levels and reordering for about
/// ninety thousand paragraphs.
@Suite struct BidiCharacterConformanceTests {
  /// One line of the file.
  struct Case {
    var scalars: [Unicode.Scalar]
    var baseDirection: TextDirection?
    var baseLevel: UInt8
    /// Nil for a character the algorithm removes.
    var levels: [UInt8?]
    var order: [Int]

    init?(_ line: Substring) {
      let fields = line.split(separator: ";", omittingEmptySubsequences: false)
      guard fields.count == 5, let baseLevel = UInt8(fields[2].trimmingCharacters(in: .whitespaces))
      else {
        return nil
      }

      scalars = fields[0].split(separator: " ").compactMap(UnicodeConformanceFile.scalar)
      switch fields[1].trimmingCharacters(in: .whitespaces) {
      case "0": baseDirection = .leftToRight
      case "1": baseDirection = .rightToLeft
      default: baseDirection = nil
      }
      self.baseLevel = baseLevel
      levels = fields[3].split(separator: " ").map { UInt8($0) }
      order = fields[4].split(separator: " ").compactMap { Int($0) }
    }

    var passes: Bool {
      let paragraph = BidiParagraph(scalars: scalars, baseDirection: baseDirection)
      guard paragraph.baseLevel == baseLevel else { return false }

      let lineLevels = BidiLineOrder.levels(ofLine: scalars.indices, in: paragraph)
      let matchesLevels = zip(lineLevels, levels).allSatisfy { actual, expected in
        expected == nil || expected == actual
      }
      let isRemoved = paragraph.isRemoved
      let actualOrder = BidiLineOrder.visualOrder(levels: lineLevels).filter { !isRemoved[$0] }
      return matchesLevels && actualOrder == order
    }
  }

  /// How many cases may fail. Every case passes with ICU's Unicode 17.0
  /// data; this number may only go down.
  static let allowedFailures = 0

  @Test func bidiCharacterTest() throws {
    let path = "ucd/BidiCharacterTest.txt"
    let file = try UnicodeConformanceFile(path: path)
    let cases = file.lines.compactMap(Case.init)
    try #require(cases.count > 90_000, "Suites/ucd is missing or short: run script/bootstrap")

    let failures = cases.count { !$0.passes }
    try ConformanceResult(
      name: "Unicode bidi",
      area: .text,
      suite: "ucd",
      path: path,
      passing: cases.count - failures,
      total: cases.count,
      upstreamTotal: cases.count,
      expectedFailures: Self.allowedFailures
    ).write()
    print(
      "BidiCharacterTest \(UnicodeConformanceFile.fetchedVersion): \(cases.count - failures) of \(cases.count) pass"
    )
    if UnicodeConformanceFile.matchesSystemVersion {
      #expect(failures <= Self.allowedFailures)
    } else {
      // Another Unicode version's character classes: a few cases differ.
      #expect(Double(failures) / Double(cases.count) < 0.01)
    }
  }
}
