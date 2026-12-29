import Foundation
import StyleOutput
import Testing

/// `offset-anchor`, `offset-distance`, `offset-position`, and `offset-rotate`
/// as `every-property.json` gives them, their initial values, and that none
/// inherits.
@Suite struct MotionPropertyTests {
  @Test func decodesFromEveryProperty() throws {
    let tree = try Fixture.everyProperty.styledTree()
    let style = tree.style(of: try #require(tree.root))

    #expect(
      style.offsetAnchor
        == .position(
          BackgroundPosition(horizontal: .length(pixels: 10), vertical: .percentage(percent: 50))))
    #expect(style.offsetDistance == .percentage(percent: 50))
    #expect(style.offsetPosition == .auto)
    #expect(style.offsetRotate == OffsetRotate(isAuto: true, degrees: 210))
  }

  @Test func initialValues() {
    let style = ComputedStyle()

    #expect(style.offsetAnchor == .auto)
    #expect(style.offsetDistance == .length(pixels: 0))
    #expect(style.offsetPosition == .normal)
    #expect(style.offsetRotate == .auto)
  }

  @Test func noneInherits() {
    var parent = ComputedStyle()
    parent.offsetAnchor = .position(.center)
    parent.offsetDistance = .length(pixels: 5)
    parent.offsetPosition = .auto
    parent.offsetRotate = OffsetRotate(isAuto: false, degrees: 30)

    let child = ComputedStyle(inheritingFrom: parent)
    #expect(child.offsetAnchor == .auto)
    #expect(child.offsetDistance == .length(pixels: 0))
    #expect(child.offsetPosition == .normal)
    #expect(child.offsetRotate == .auto)
  }

  @Test func aRotationWithoutAutoOrAnAngleLeavesItsMemberOut() throws {
    let encoded = try JSONEncoder().encode(OffsetRotate(isAuto: false, degrees: 30))
    #expect(String(decoding: encoded, as: UTF8.self) == #"{"degrees":30}"#)
  }
}
