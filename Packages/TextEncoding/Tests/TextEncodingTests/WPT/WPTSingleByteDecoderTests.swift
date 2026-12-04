import Foundation
import Testing
import TextEncoding

/// The table in encoding/textdecoder-fatal-single-byte.any.js, ported to JSON.
private struct FatalFixture: Decodable {
  struct Entry: Decodable {
    let encoding: String
    /// The bytes the encoding has no code point for, in hexadecimal.
    let bad: String
  }

  let upstream: String
  let singleByteEncodings: [Entry]
}

/// The web-platform-tests single-byte tests. The loops are ported; the labels
/// and indexes are read from upstream's `encoding/resources/`.
@Suite struct WPTSingleByteDecoderTests {
  /// encoding/single-byte-decoder.any.js
  ///
  /// Upstream decodes the bytes 0 to 254 once with `TextDecoder` and once
  /// through `XMLHttpRequest`, which runs the standard's "decode" hook; here
  /// the hook is called directly.
  @Test func singleByteDecoder() throws {
    let indexes = try WPTSingleByteIndexes().indexes
    let bytes = Array(UInt8(0)..<255)
    var results: [ConformanceCaseResult] = []

    for entry in try WPTEncodingsTable().singleByteEntries {
      let indexName = entry.name == "ISO-8859-8-I" ? "ISO-8859-8" : entry.name
      let index = try #require(indexes[indexName])
      let expected = bytes.map { byte in
        byte < 0x80 ? UInt32(byte) : index[Int(byte) - 0x80] ?? 0xFFFD
      }

      for label in entry.labels {
        let hookOutput = Encoding(label: label)?.decode(bytes)
        results.append(
          ConformanceCaseResult(
            name: "\(entry.name): \(label) (XMLHttpRequest)",
            failure: Self.failure(output: hookOutput, expected: expected)
          )
        )

        var decoder = TextDecoder(label: label)
        let decoderOutput = try? decoder?.decode(bytes)
        var failure = Self.failure(output: decoderOutput, expected: expected)
        if decoder?.encoding.name.lowercased() != entry.name.lowercased() {
          failure = "wrong encoding"
        }
        results.append(
          ConformanceCaseResult(name: "\(entry.name): \(label) (TextDecoder)", failure: failure)
        )
      }
    }
    try ConformanceRatchet(upstream: "encoding/single-byte-decoder.any.js").check(results)
  }

  private static func failure(output: String?, expected: [UInt32]) -> String? {
    guard let output else { return "no output" }
    let scalars = output.unicodeScalars.map(\.value)
    guard scalars != expected else { return nil }
    let common = min(scalars.count, expected.count)
    let position = (0..<common).first { scalars[$0] != expected[$0] } ?? common
    return "differs at byte \(position)"
  }

  /// encoding/textdecoder-fatal-single-byte.any.js
  ///
  /// The table of bytes without a code point is ported by hand into
  /// `Tests/Fixtures/WPTData/`.
  @Test func fatalSingleByte() throws {
    let path = "WPTData/encoding/textdecoder-fatal-single-byte.any.js.json"
    let data = try Data(contentsOf: Fixtures.root.appending(path: path))
    let fixture = try JSONDecoder().decode(FatalFixture.self, from: data)
    var results: [ConformanceCaseResult] = []

    for entry in fixture.singleByteEncodings {
      let bad = Set(Hexadecimal.bytes(entry.bad))
      for byte in UInt8.min...UInt8.max {
        var decoder = TextDecoder(label: entry.encoding, fatal: true)
        let output = try? decoder?.decode([byte])
        if bad.contains(byte) {
          results.append(
            ConformanceCaseResult(
              name: "Throw due to fatal flag: \(entry.encoding) doesn't have a pointer \(byte)",
              failure: output == nil ? nil : "did not throw"
            )
          )
        } else {
          results.append(
            ConformanceCaseResult(
              name: "Not throw: \(entry.encoding) has a pointer \(byte)",
              failure: output == nil ? "threw" : nil
            )
          )
        }
      }
    }
    try ConformanceRatchet(upstream: fixture.upstream).check(results)
  }
}
