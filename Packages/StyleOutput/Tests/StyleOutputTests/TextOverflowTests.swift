import Foundation
import StyleOutput
import Testing

@Suite struct TextOverflowTests {
  @Test(arguments: [
    (#""ellipsis""#, TextOverflow.end(.ellipsis)),
    (#"{"string":"-"}"#, .end(.string("-"))),
    (#"["clip","ellipsis"]"#, .sides(left: .clip, right: .ellipsis)),
  ])
  func readsAndWritesItsForm(json: String, overflow: TextOverflow) throws {
    #expect(try JSONDecoder().decode(TextOverflow.self, from: Data(json.utf8)) == overflow)
    #expect(String(decoding: try JSONEncoder().encode(overflow), as: UTF8.self) == json)
  }

  @Test func refusesAnUnknownKeyword() {
    let json = Data(#""fade""#.utf8)
    #expect(throws: DecodingError.self) { try JSONDecoder().decode(TextOverflow.self, from: json) }
  }

  @Test func oneValueIsTheEndEdge() {
    let overflow = TextOverflow.end(.ellipsis)
    #expect(overflow.marks(in: .leftToRight) == (.clip, .ellipsis))
    #expect(overflow.marks(in: .rightToLeft) == (.ellipsis, .clip))
  }

  @Test func twoValuesAreTheLeftAndTheRight() {
    let overflow = TextOverflow.sides(left: .string("-"), right: .ellipsis)
    #expect(overflow.marks(in: .leftToRight) == (.string("-"), .ellipsis))
    #expect(overflow.marks(in: .rightToLeft) == (.string("-"), .ellipsis))
  }
}
