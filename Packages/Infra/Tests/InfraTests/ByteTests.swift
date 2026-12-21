import ConformanceRunner
import Foundation
import Testing

@testable import Infra

/// Infra's byte operations, against `Tests/Fixtures/infra/Bytes/operations.json`, a home-grown
/// row.
struct ByteTests {
  static let file = "Bytes/operations.json"

  static let checks: [String: HomeGrownRow.Check] = [
    // Each ASCII byte as a code point.
    "asciiDecode": { entry in
      .comparing(expected: entry[1] as? String, actual: try Fixtures.bytes(entry[0]).asciiDecoded())
    },
    // Each ASCII code point as a byte.
    "asciiEncode": { entry in
      let input = try #require(entry[0] as? String)
      return .comparing(expected: try Fixtures.bytes(entry[1]), actual: input.asciiEncoded())
    },
    // The UTF-8 of ASCII whitespace: every byte of the list is, or every one is not.
    "asciiWhitespaceByte": { entry in
      let bytes = try Fixtures.bytes(entry[0])
      let expected = try #require(entry[1] as? Bool)
      return .comparing(
        expected: bytes.map { _ in expected }, actual: bytes.map(\.isASCIIWhitespaceByte))
    },
    // Only ASCII case is ignored.
    "byteCaseInsensitive": { entry in
      let pair = try #require(entry[0] as? [Any])
      let match = try Fixtures.bytes(pair[0]).isByteCaseInsensitiveMatch(Fixtures.bytes(pair[1]))
      return .comparing(expected: entry[1] as? Bool, actual: match)
    },
    // Ordered by each byte, then by length.
    "byteLessThan": { entry in
      let pair = try #require(entry[0] as? [Any])
      let lessThan = try Fixtures.bytes(pair[0]).isByteLessThan(Fixtures.bytes(pair[1]))
      return .comparing(expected: entry[1] as? Bool, actual: lessThan)
    },
    "byteLowercase": { entry in
      .comparing(
        expected: try Fixtures.bytes(entry[1]),
        actual: try Fixtures.bytes(entry[0]).byteLowercased())
    },
    "byteUppercase": { entry in
      .comparing(
        expected: try Fixtures.bytes(entry[1]),
        actual: try Fixtures.bytes(entry[0]).byteUppercased())
    },
    // Each byte as a code point.
    "isomorphicDecode": { entry in
      .comparing(
        expected: entry[1] as? String, actual: try Fixtures.bytes(entry[0]).isomorphicDecoded())
    },
    // Each code point as a byte.
    "isomorphicEncode": { entry in
      let input = try #require(entry[0] as? String)
      return .comparing(expected: try Fixtures.bytes(entry[1]), actual: input.isomorphicEncoded())
    },
  ]

  @Test func checksEachOperationInTheFixtures() throws {
    let results = try HomeGrownRow.results(ofOperationsIn: Self.file, checks: Self.checks)
    try HomeGrownRow.check(Self.file, results)
  }
}
