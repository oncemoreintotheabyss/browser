import Testing

@testable import Typesetting

/// The Unicode Bidirectional Algorithm measured against Unicode's
/// `BidiTest.txt`: sequences of bidi classes rather than characters, each
/// run with every paragraph direction its bitset names, about seven hundred
/// and seventy thousand cases.
///
/// The algorithm only sees a character's class, so each class is run as one
/// character that has it.
@Suite struct BidiTestConformanceTests {
  /// A character of each bidi class.
  static let representatives: [Substring: Unicode.Scalar] = [
    "AL": "\u{0627}",
    "AN": "\u{0660}",
    "B": "\u{2029}",
    "BN": "\u{00AD}",
    "CS": ",",
    "EN": "0",
    "ES": "+",
    "ET": "$",
    "FSI": "\u{2068}",
    "L": "a",
    "LRE": "\u{202A}",
    "LRI": "\u{2066}",
    "LRO": "\u{202D}",
    "NSM": "\u{0300}",
    "ON": "!",
    "PDF": "\u{202C}",
    "PDI": "\u{2069}",
    "R": "\u{05D0}",
    "RLE": "\u{202B}",
    "RLI": "\u{2067}",
    "RLO": "\u{202E}",
    "S": "\t",
    "WS": " ",
  ]

  /// The paragraph directions a line's bitset can name: 1 is auto, 2 is
  /// left to right, 4 is right to left.
  static let directions: [(bit: Int, direction: TextDirection?)] = [
    (1, nil), (2, .leftToRight), (4, .rightToLeft),
  ]

  /// The expected levels and order, which apply to every line after them
  /// until the next.
  struct Expectation {
    /// Nil for a character the algorithm removes.
    var levels: [UInt8?] = []
    var order: [Int] = []
  }

  /// How many cases may fail; this number may only go down.
  static let allowedFailures = 0

  @Test func bidiTest() throws {
    let path = "ucd/BidiTest.txt"
    let file = try UnicodeConformanceFile(path: path)
    var expectation = Expectation()
    var total = 0
    var failures = 0
    for line in file.lines {
      if line.hasPrefix("@Levels:") {
        expectation.levels = Self.fields(line).map { UInt8($0) }
      } else if line.hasPrefix("@Reorder:") {
        expectation.order = Self.fields(line).compactMap { Int($0) }
      } else if let cases = Self.cases(line) {
        for direction in cases.directions {
          total += 1
          if !Self.passes(cases.scalars, direction: direction, expectation: expectation) {
            failures += 1
          }
        }
      }
    }
    try #require(total > 700_000, "Suites/ucd is missing or short: run script/bootstrap")

    try ConformanceResult(
      name: "Unicode bidi",
      area: .text,
      suite: "ucd",
      path: path,
      passing: total - failures,
      total: total,
      upstreamTotal: total,
      expectedFailures: Self.allowedFailures
    ).write()
    print("BidiTest \(UnicodeConformanceFile.fetchedVersion): \(total - failures) of \(total) pass")
    if UnicodeConformanceFile.matchesSystemVersion {
      #expect(failures <= Self.allowedFailures)
    }
  }

  /// The whitespace-separated values after a line's `@Name:` label.
  static func fields(_ line: Substring) -> [Substring] {
    line.drop { $0 != ":" }.dropFirst().split(whereSeparator: \.isWhitespace)
  }

  /// A data line: its classes as characters, and the directions to run them in.
  static func cases(
    _ line: Substring
  ) -> (scalars: [Unicode.Scalar], directions: [TextDirection?])? {
    let parts = line.split(separator: ";")
    guard parts.count == 2, let bitset = Int(parts[1].trimmingCharacters(in: .whitespaces)) else {
      return nil
    }
    let scalars = parts[0].split(whereSeparator: \.isWhitespace).compactMap { representatives[$0] }
    let directions = directions.filter { bitset & $0.bit != 0 }.map(\.direction)
    return (scalars, directions)
  }

  static func passes(
    _ scalars: [Unicode.Scalar], direction: TextDirection?, expectation: Expectation
  ) -> Bool {
    let paragraph = BidiParagraph(scalars: scalars, baseDirection: direction)
    let lineLevels = BidiLineOrder.levels(ofLine: scalars.indices, in: paragraph)
    let matchesLevels =
      lineLevels.count == expectation.levels.count
      && zip(lineLevels, expectation.levels).allSatisfy { actual, expected in
        expected == nil || expected == actual
      }
    let isRemoved = paragraph.isRemoved
    let actualOrder = BidiLineOrder.visualOrder(levels: lineLevels).filter { !isRemoved[$0] }
    return matchesLevels && actualOrder == expectation.order
  }
}
