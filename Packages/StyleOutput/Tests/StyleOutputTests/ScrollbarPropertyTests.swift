import Foundation
import StyleOutput
import Testing

/// `scrollbar-color` and `scrollbar-width`, as `every-property.json` gives
/// them, their initial values, and which of them inherits.
@Suite struct ScrollbarPropertyTests {
  @Test func decodesFromEveryProperty() throws {
    let tree = try Fixture.everyProperty.styledTree()
    let style = tree.style(of: try #require(tree.root))
    let red = StyleColor.absolute(AbsoluteColor(red: 1, green: 0, blue: 0, alpha: 1))

    #expect(style.scrollbarColor == .colors(thumb: red, track: .currentColor))
    #expect(style.scrollbarWidth == .thin)
  }

  @Test func scrollbarColorReadsAndWritesAuto() throws {
    let json = #""auto""#
    let decoded = try JSONDecoder().decode(ScrollbarColor.self, from: Data(json.utf8))
    let encoded = String(decoding: try JSONEncoder().encode(decoded), as: UTF8.self)

    #expect(decoded == .auto)
    #expect(encoded == json)
  }

  @Test func initialValuesAreAuto() {
    #expect(ComputedStyle().scrollbarColor == .auto)
    #expect(ComputedStyle().scrollbarWidth == .auto)
  }

  @Test func onlyScrollbarColorInherits() {
    var parent = ComputedStyle()
    parent.scrollbarColor = .colors(thumb: .transparent, track: .transparent)
    parent.scrollbarWidth = .none

    let child = ComputedStyle(inheritingFrom: parent)

    #expect(child.scrollbarColor == parent.scrollbarColor)
    #expect(child.scrollbarWidth == .auto)
  }
}
