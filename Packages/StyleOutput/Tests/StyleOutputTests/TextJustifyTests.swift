import Foundation
import Testing

@testable import StyleOutput

@Suite struct TextJustifyTests {
  @Test func decodesItsKeyword() throws {
    let data = Data(#"{ "text-justify": "inter-character" }"#.utf8)
    let style = try JSONDecoder().decode(ComputedStyle.self, from: data)

    #expect(style.textJustify == .interCharacter)
    #expect(ComputedStyle().textJustify == .auto)
  }

  @Test func inherits() {
    #expect(StyleProperty.textJustify.isInherited)
  }
}
