import ConformanceRunner
import Foundation
import Testing

@testable import Infra

/// Infra's forgiving-base64 decode and encode, against `Tests/Fixtures/infra/ForgivingBase64`,
/// each file a home-grown row.
struct ForgivingBase64Tests {
  /// Each case is `[input, bytes]`, with null bytes for failure.
  @Test func decodesEachInputInTheFixtures() throws {
    let path = "ForgivingBase64/decode.json"
    let results = HomeGrownRow.results(try Fixtures.cases(path)) { entry in
      let input = try #require(entry[0] as? String)
      let expected = entry[1] is NSNull ? nil : try Fixtures.bytes(entry[1])
      return .comparing(expected: expected, actual: ForgivingBase64.decode(input))
    }
    try HomeGrownRow.check(path, results)
  }

  /// Each case is `[bytes, output]`.
  @Test func encodesEachInputInTheFixtures() throws {
    let path = "ForgivingBase64/encode.json"
    let results = HomeGrownRow.results(try Fixtures.cases(path)) { entry in
      let input = try Fixtures.bytes(entry[0])
      let expected = try #require(entry[1] as? String)
      return .comparing(expected: expected, actual: ForgivingBase64.encode(input))
    }
    try HomeGrownRow.check(path, results)
  }

  @Test func decodingWhatItEncodesGivesTheBytesBack() {
    let bytes = (0...255).map { UInt8($0) }
    #expect(ForgivingBase64.decode(ForgivingBase64.encode(bytes)) == bytes)
  }
}
