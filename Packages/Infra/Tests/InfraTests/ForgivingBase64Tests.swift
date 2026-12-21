import Foundation
import Testing

@testable import Infra

/// Infra's forgiving-base64 decode and encode, against `Tests/Fixtures/infra/ForgivingBase64`.
struct ForgivingBase64Tests {
  /// Each case is `[input, bytes]`, with null bytes for failure.
  @Test func decodesEachInputInTheFixtures() throws {
    for entry in try Fixtures.cases("ForgivingBase64/decode.json") {
      let input = try #require(entry[0] as? String)
      let expected = entry[1] is NSNull ? nil : try Fixtures.bytes(entry[1])
      #expect(ForgivingBase64.decode(input) == expected, "\(input.debugDescription)")
    }
  }

  /// Each case is `[bytes, output]`.
  @Test func encodesEachInputInTheFixtures() throws {
    for entry in try Fixtures.cases("ForgivingBase64/encode.json") {
      let input = try Fixtures.bytes(entry[0])
      let expected = try #require(entry[1] as? String)
      #expect(ForgivingBase64.encode(input) == expected, "\(input)")
    }
  }

  @Test func decodingWhatItEncodesGivesTheBytesBack() {
    let bytes = (0...255).map { UInt8($0) }
    #expect(ForgivingBase64.decode(ForgivingBase64.encode(bytes)) == bytes)
  }
}
