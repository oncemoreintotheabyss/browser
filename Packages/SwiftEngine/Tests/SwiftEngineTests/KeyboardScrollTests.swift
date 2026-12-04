import SwiftUI
import Testing

@testable import SwiftEngine

/// Where each scrolling key goes from 1,000 pixels down a page whose
/// viewport is 600 tall.
@Suite struct KeyboardScrollTests {
  private func position(after scroll: KeyboardScroll) -> Double {
    scroll.position(from: 1000, viewportHeight: 600)
  }

  @Test func arrowsMoveByALine() {
    #expect(position(after: .lineDown) == 1040)
    #expect(position(after: .lineUp) == 960)
  }

  @Test func pagesMoveBySevenEighthsOfTheViewport() {
    #expect(position(after: .pageDown) == 1525)
    #expect(position(after: .pageUp) == 475)
  }

  @Test func homeAndEndGoToTheEnds() {
    #expect(position(after: .top) == 0)
    #expect(position(after: .bottom) == .infinity)
  }

  @Test func keysAndModifiersChooseTheScroll() {
    #expect(KeyboardScroll(key: .space, modifiers: []) == .pageDown)
    #expect(KeyboardScroll(key: .space, modifiers: .shift) == .pageUp)
    #expect(KeyboardScroll(key: .upArrow, modifiers: .command) == .top)
    #expect(KeyboardScroll(key: .downArrow, modifiers: [.numericPad, .capsLock]) == .lineDown)
    #expect(KeyboardScroll(key: .downArrow, modifiers: .option) == nil)
    #expect(KeyboardScroll(key: "a", modifiers: []) == nil)
  }
}
