import Foundation
import Testing
import TextEncoding

/// The standard's hooks (`decode`, `UTF-8 decode`, and so on) against
/// `Tests/Fixtures/Decoding/hooks.json`.
@Suite struct DecodeHookTests {
  struct HookFixture: Decodable {
    let cases: [Case]
  }

  struct Case: Decodable, CustomTestStringConvertible {
    let name: String
    let hook: String
    let label: String?
    let bytes: String
    let expected: String?
    let `throws`: Bool?

    var testDescription: String { name }
  }

  static let cases: [Case] = {
    let url = Fixtures.root.appending(path: "Decoding/hooks.json")
    let data = try? Data(contentsOf: url)
    let fixture = data.flatMap { try? JSONDecoder().decode(HookFixture.self, from: $0) }
    return fixture?.cases ?? []
  }()

  @Test func thereAreCases() {
    #expect(!Self.cases.isEmpty)
  }

  @Test(arguments: cases)
  func hook(testCase: Case) throws {
    let bytes = Hexadecimal.bytes(testCase.bytes)
    let result: String?
    switch testCase.hook {
    case "decode":
      let encoding = try #require(Encoding(label: testCase.label ?? ""))
      result = encoding.decode(bytes)
    case "utf8Decode":
      result = Encoding.utf8Decode(bytes)
    case "utf8DecodeWithoutBOM":
      result = Encoding.utf8DecodeWithoutBOM(bytes)
    case "utf8DecodeWithoutBOMOrFail":
      result = try? Encoding.utf8DecodeWithoutBOMOrFail(bytes)
    default:
      Issue.record("unknown hook \(testCase.hook)")
      return
    }

    if testCase.throws == true {
      #expect(result == nil)
    } else {
      let expected = try #require(testCase.expected)
      #expect(result.map(Hexadecimal.scalars) == Hexadecimal.normalized(expected))
    }
  }

  @Test func decodeTakesAnySequenceOfBytes() {
    let bytes: [UInt8] = [0xEF, 0xBB, 0xBF, 0x68, 0x69]
    #expect(Encoding.utf8.decode(bytes.lazy.map { $0 }) == "hi")
    #expect(Encoding.utf8.decode(AnySequence(bytes)) == "hi")
    #expect(Encoding.utf8Decode(bytes[...]) == "hi")
  }

  @Test func utf8EncodeIsTheUTF8OfTheString() {
    #expect(Encoding.utf8Encode("") == [])
    #expect(
      Encoding.utf8Encode("z\u{A2}\u{6C34}\u{1D11E}") == [
        0x7A, 0xC2, 0xA2, 0xE6, 0xB0, 0xB4, 0xF0, 0x9D, 0x84, 0x9E,
      ])
    #expect(Encoding.utf8Encode("\u{FEFF}") == [0xEF, 0xBB, 0xBF])
  }
}
