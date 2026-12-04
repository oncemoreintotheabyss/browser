import DisplayList
import Testing

@testable import SwiftEngine

@Suite struct PageBandsTests {
  private let fill = Command.fillRectangle(
    rectangle: Rectangle(left: 0, top: 0, width: 10, height: 10), color: .white)

  @Test func aShortPageIsOneBand() {
    let bands = PageBands(
      displayList: DisplayList(commands: [fill]), contentSize: Size(width: 800, height: 600))
    #expect(bands.count == 1)
    #expect(bands.size(ofBand: 0) == Size(width: 800, height: 600))
    #expect(bands.displayList(ofBand: 0).commands == [fill])
  }

  @Test func aLongPageIsCutIntoBandsWithAShorterLastOne() {
    let bands = PageBands(
      displayList: DisplayList(commands: [fill]), contentSize: Size(width: 800, height: 2500))
    #expect(bands.count == 3)
    #expect(bands.size(ofBand: 1) == Size(width: 800, height: 1024))
    #expect(bands.size(ofBand: 2) == Size(width: 800, height: 452))
  }

  @Test func aLaterBandDrawsTheListMovedUp() {
    let bands = PageBands(
      displayList: DisplayList(commands: [fill]), contentSize: Size(width: 800, height: 2500))
    let moveUp = AffineTransform(
      scaleX: 1, shearY: 0, shearX: 0, scaleY: 1, translationX: 0, translationY: -2048)
    #expect(
      bands.displayList(ofBand: 2).commands == [
        .pushTransform(transform: moveUp), fill, .popTransform,
      ])
  }
}
