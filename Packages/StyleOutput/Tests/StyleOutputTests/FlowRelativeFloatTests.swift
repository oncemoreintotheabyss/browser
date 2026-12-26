import Foundation
import StyleOutput
import Testing

/// `float` and `clear` keep `inline-start` and `inline-end` as computed values (CSS Logical
/// Properties 1, section 2.1), written in JSON as the keywords.
@Suite struct FlowRelativeFloatTests {
  @Test(arguments: [(#""inline-start""#, FloatSide.inlineStart), (#""inline-end""#, .inlineEnd)])
  func readsAndWritesFloat(json: String, expected: FloatSide) throws {
    let side = try JSONDecoder().decode(FloatSide.self, from: Data(json.utf8))
    #expect(side == expected)
    #expect(String(decoding: try JSONEncoder().encode(side), as: UTF8.self) == json)
  }

  @Test(arguments: [(#""inline-start""#, Clear.inlineStart), (#""inline-end""#, .inlineEnd)])
  func readsAndWritesClear(json: String, expected: Clear) throws {
    let clear = try JSONDecoder().decode(Clear.self, from: Data(json.utf8))
    #expect(clear == expected)
    #expect(String(decoding: try JSONEncoder().encode(clear), as: UTF8.self) == json)
  }
}
