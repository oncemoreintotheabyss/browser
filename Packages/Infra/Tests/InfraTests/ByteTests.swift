import Foundation
import Testing

@testable import Infra

/// Infra's byte operations, against `Tests/Fixtures/infra/Bytes/operations.json`.
struct ByteTests {
  static let file = "Bytes/operations.json"

  @Test func isomorphicDecodeGivesEachByteAsACodePoint() throws {
    for entry in try Fixtures.cases(Self.file, operation: "isomorphicDecode") {
      #expect(try Fixtures.bytes(entry[0]).isomorphicDecoded() == entry[1] as? String)
    }
  }

  @Test func isomorphicEncodeGivesEachCodePointAsAByte() throws {
    for entry in try Fixtures.cases(Self.file, operation: "isomorphicEncode") {
      let input = try #require(entry[0] as? String)
      #expect(input.isomorphicEncoded() == (try Fixtures.bytes(entry[1])))
    }
  }

  @Test func asciiDecodeGivesEachASCIIByteAsACodePoint() throws {
    for entry in try Fixtures.cases(Self.file, operation: "asciiDecode") {
      let input = try Fixtures.bytes(entry[0])
      #expect(input.asciiDecoded() == entry[1] as? String, "\(input)")
    }
  }

  @Test func asciiEncodeGivesEachASCIICodePointAsAByte() throws {
    for entry in try Fixtures.cases(Self.file, operation: "asciiEncode") {
      let input = try #require(entry[0] as? String)
      #expect(input.asciiEncoded() == (try Fixtures.bytes(entry[1])), "\(input.debugDescription)")
    }
  }

  @Test(arguments: ["byteLowercase", "byteUppercase"])
  func changesTheCaseOfASCIILetterBytes(operation: String) throws {
    for entry in try Fixtures.cases(Self.file, operation: operation) {
      let input = try Fixtures.bytes(entry[0])
      let output = operation == "byteLowercase" ? input.byteLowercased() : input.byteUppercased()
      #expect(output == (try Fixtures.bytes(entry[1])), "\(input)")
    }
  }

  @Test func byteCaseInsensitiveMatchIgnoresOnlyASCIICase() throws {
    for entry in try Fixtures.cases(Self.file, operation: "byteCaseInsensitive") {
      let pair = try #require(entry[0] as? [Any])
      let match = try Fixtures.bytes(pair[0]).isByteCaseInsensitiveMatch(Fixtures.bytes(pair[1]))
      #expect(match == entry[1] as? Bool, "\(pair)")
    }
  }

  @Test func byteLessThanOrdersByEachByteThenByLength() throws {
    for entry in try Fixtures.cases(Self.file, operation: "byteLessThan") {
      let pair = try #require(entry[0] as? [Any])
      let lessThan = try Fixtures.bytes(pair[0]).isByteLessThan(Fixtures.bytes(pair[1]))
      #expect(lessThan == entry[1] as? Bool, "\(pair)")
    }
  }

  @Test func asciiWhitespaceBytesAreTheUTF8OfASCIIWhitespace() throws {
    for entry in try Fixtures.cases(Self.file, operation: "asciiWhitespaceByte") {
      for byte in try Fixtures.bytes(entry[0]) {
        #expect(byte.isASCIIWhitespaceByte == entry[1] as? Bool, "\(byte)")
      }
    }
  }
}
