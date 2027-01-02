import Foundation
import StyleOutput
import Testing

@Suite struct TextAlignLastTests {
  @Test func decodesItsKeyword() throws {
    let data = Data(#"{ "text-align-last": "justify" }"#.utf8)
    let style = try JSONDecoder().decode(ComputedStyle.self, from: data)

    #expect(style.textAlignLast == .justify)
    #expect(ComputedStyle().textAlignLast == .auto)
  }

  @Test func inherits() {
    #expect(StyleProperty.textAlignLast.isInherited)
  }

  @Test func autoFollowsTextAlignExceptJustify() {
    #expect(TextAlignLast.auto.resolved(textAlign: .center) == .center)
    #expect(TextAlignLast.auto.resolved(textAlign: .justify) == .start)
    #expect(TextAlignLast.end.resolved(textAlign: .justify) == .end)
  }
}
