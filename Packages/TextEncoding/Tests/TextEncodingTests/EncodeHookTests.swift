import Foundation
import Testing
import TextEncoding

/// The standard's encoding hooks (`encode`, `encode or fail`) against
/// `Tests/Fixtures/Hooks/encode.json`.
@Suite struct EncodeHookTests {
  struct HookFixture: Decodable {
    let cases: [Case]
  }

  struct Case: Decodable, CustomTestStringConvertible {
    let name: String
    let hook: String
    let label: String
    let scalars: String
    let expected: String
    let error: String?

    var testDescription: String { name }
  }

  static let cases: [Case] = {
    let url = Fixtures.root.appending(path: "Hooks/encode.json")
    let data = try? Data(contentsOf: url)
    let fixture = data.flatMap { try? JSONDecoder().decode(HookFixture.self, from: $0) }
    return fixture?.cases ?? []
  }()

  @Test func thereAreCases() {
    #expect(!Self.cases.isEmpty)
  }

  @Test(arguments: cases)
  func hook(testCase: Case) throws {
    let encoding = try #require(Encoding(label: testCase.label))
    let input = Self.string(testCase.scalars)
    let expected = Hexadecimal.bytes(testCase.expected)
    switch testCase.hook {
    case "encode":
      #expect(encoding.encode(input) == expected)
    case "encodeOrFail":
      var encoder = StreamingEncoder(encoding: encoding)
      var scalars = input.unicodeScalars.makeIterator()
      var output: [UInt8] = []
      let error = encoder.encodeOrFail(&scalars, into: &output)
      #expect(output == expected)
      #expect(error.map { Hexadecimal.scalars(String($0)) } == testCase.error)
    default:
      Issue.record("unknown hook \(testCase.hook)")
    }
  }

  @Test func encodeOrFailCarriesOnAfterAnError() {
    var encoder = StreamingEncoder(encoding: .eucKR)
    var scalars = "A\u{E01}\u{AC00}\u{3B1}".unicodeScalars.makeIterator()
    var output: [UInt8] = []
    var errors: [Unicode.Scalar] = []
    while let error = encoder.encodeOrFail(&scalars, into: &output) {
      errors.append(error)
    }
    #expect(output == [0x41, 0xB0, 0xA1, 0xA5, 0xE1])
    #expect(errors == ["\u{E01}"])
  }

  /// "41 20AC" to "A€".
  private static func string(_ text: String) -> String {
    let scalars = text.split(separator: " ").map { Unicode.Scalar(UInt32($0, radix: 16)!)! }
    return String(String.UnicodeScalarView(scalars))
  }
}
