import Foundation
import StyleOutput
import Testing

/// The Scroll Snap properties as `every-property.json` gives them, their
/// initial values, and that none inherits.
@Suite struct ScrollSnapPropertyTests {
  @Test func decodesFromEveryProperty() throws {
    let tree = try Fixture.everyProperty.styledTree()
    let style = tree.style(of: try #require(tree.root))

    #expect(style.scrollInitialTarget == .nearest)
    #expect(style.scrollMarginTop == 2)
    #expect(style.scrollMarginRight == 3)
    #expect(style.scrollMarginBottom == 4)
    #expect(style.scrollMarginLeft == -1)
    #expect(style.scrollPaddingTop == .length(pixels: 6))
    #expect(style.scrollPaddingRight == .length(pixels: 7))
    #expect(style.scrollPaddingBottom == .percentage(percent: 10))
    #expect(style.scrollPaddingLeft == .length(pixels: 5))
    #expect(style.scrollSnapAlign == ScrollSnapAlign(block: .start, inline: .center))
    #expect(style.scrollSnapStop == .always)
    #expect(style.scrollSnapType == .snaps(axis: .horizontal, strictness: .mandatory))
  }

  @Test func initialValues() {
    let style = ComputedStyle()

    #expect(style.scrollInitialTarget == .none)
    #expect(style.scrollMarginTop == 0)
    #expect(style.scrollPaddingTop == .auto)
    #expect(style.scrollSnapAlign == .none)
    #expect(style.scrollSnapStop == .normal)
    #expect(style.scrollSnapType == .none)
  }

  @Test func noneInherits() {
    var parent = ComputedStyle()
    parent.scrollMarginTop = 5
    parent.scrollSnapType = .snaps(axis: .vertical, strictness: .proximity)

    let child = ComputedStyle(inheritingFrom: parent)
    #expect(child.scrollMarginTop == 0)
    #expect(child.scrollSnapType == .none)
  }

  @Test func proximityIsLeftOutOfTheJSON() throws {
    let type = ScrollSnapType.snaps(axis: .vertical, strictness: .proximity)
    let encoded = try JSONEncoder().encode(type)
    #expect(String(decoding: encoded, as: UTF8.self) == #"{"axis":"y"}"#)
  }
}
