import Foundation
import Testing
import TextEncoding

/// The tables in encoding/legacy-mb-schinese/gbk/gbk-decoder.any.js, ported to JSON.
private struct GBKFixture: Decodable {
  let upstream: String
  let gbkPointers: [Int]
  /// Rows of code points in hexadecimal, in the order of `gbkPointers`.
  let codePoints: [String]
}

/// encoding/legacy-mb-schinese/
@Suite struct WPTGB18030Tests {
  /// encoding/legacy-mb-schinese/gb18030/gb18030-decoder.any.js
  ///
  /// The explicit cases are ported to `Tests/Fixtures/WPTData/`; the loop over
  /// the ranges is ported here and reads upstream's `resources/ranges.js`.
  @Test func gb18030Decoder() throws {
    let path = "WPTData/encoding/legacy-mb-schinese/gb18030/gb18030-decoder.any.js.json"
    let fixture = try DecodingFixture(path: path)
    var results = fixture.run()

    for (number, range) in try Self.upstreamRanges().enumerated() {
      let pointer = range.pointer
      let bytes: [UInt8] = [
        UInt8(pointer / 12600 + 0x81),
        UInt8(pointer % 12600 / 1260 + 0x30),
        UInt8(pointer % 1260 / 10 + 0x81),
        UInt8(pointer % 10 + 0x30),
      ]
      var failure: String?
      for label in ["gb18030", "gbk"] {
        var decoder = TextDecoder(label: label)
        let output = try? decoder?.decode(bytes)
        if output != String(range.scalar) {
          failure = "\(label): got \(output.map(Hexadecimal.scalars) ?? "nothing")"
        }
      }
      results.append(
        ConformanceCaseResult(name: "gb18030 decoder: range \(number)", failure: failure))
    }
    try ConformanceRatchet(upstream: try #require(fixture.upstream)).check(results)
  }

  /// Reads `resources/ranges.js`, a JavaScript array with one range per line:
  ///
  ///     [36, "¥"],
  ///     [189000, "\u{10000}"]
  private static func upstreamRanges() throws -> [(pointer: Int, scalar: Unicode.Scalar)] {
    let url = Fixtures.wptEncoding.appending(
      path: "legacy-mb-schinese/gb18030/resources/ranges.js")
    let script = try String(contentsOf: url, encoding: .utf8)
    var ranges: [(pointer: Int, scalar: Unicode.Scalar)] = []
    for line in script.split(separator: "\n") {
      let trimmed = line.trimmingCharacters(in: .whitespaces)
      guard trimmed.hasPrefix("["), let comma = trimmed.firstIndex(of: ","),
        let escape = trimmed.range(of: "\\u"), let quote = trimmed.lastIndex(of: "\"")
      else { continue }
      let pointerText = trimmed[trimmed.index(after: trimmed.startIndex)..<comma]
      let hexadecimal = trimmed[escape.upperBound..<quote].filter(\.isHexDigit)
      guard let pointer = Int(pointerText), let value = UInt32(hexadecimal, radix: 16),
        let scalar = Unicode.Scalar(value)
      else { throw CocoaError(.fileReadCorruptFile) }
      ranges.append((pointer: pointer, scalar: scalar))
    }
    guard !ranges.isEmpty else { throw CocoaError(.fileReadCorruptFile) }
    return ranges
  }

  /// encoding/legacy-mb-schinese/gbk/gbk-decoder.any.js
  @Test func gbkDecoder() throws {
    let path = "WPTData/encoding/legacy-mb-schinese/gbk/gbk-decoder.any.js.json"
    let data = try Data(contentsOf: Fixtures.root.appending(path: path))
    let fixture = try JSONDecoder().decode(GBKFixture.self, from: data)
    let codePoints = fixture.codePoints.joined(separator: " ").split(separator: " ")
    try #require(codePoints.count == fixture.gbkPointers.count)

    var results: [ConformanceCaseResult] = []
    for (pointer, codePoint) in zip(fixture.gbkPointers, codePoints) {
      let lead = UInt8(pointer / 190 + 0x81)
      let trail = pointer % 190
      let offset = trail < 0x3F ? 0x40 : 0x41
      var decoder = TextDecoder(label: "GBK")
      let output = try? decoder?.decode([lead, UInt8(trail + offset)])
      let expected = Hexadecimal.normalized(String(codePoint))
      let actual = output.map(Hexadecimal.scalars)
      results.append(
        ConformanceCaseResult(
          name: "gbk pointer: \(pointer)",
          failure: actual == expected ? nil : "expected \(expected), got \(actual ?? "nothing")"
        )
      )
    }
    try ConformanceRatchet(upstream: fixture.upstream).check(results)
  }
}
