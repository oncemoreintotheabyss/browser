import DisplayList
import Foundation
import Testing

@testable import SwiftEngine

/// Presses counted into double- and triple-clicks.
@Suite struct ClickCounterTests {
  private let start = Date(timeIntervalSinceReferenceDate: 0)

  @Test func quickPressesInOnePlaceCountUpToThree() {
    var counter = ClickCounter()
    let counts = (0..<4).map { index in
      counter.press(at: Point(x: 10, y: 10), time: start.addingTimeInterval(Double(index) * 0.2))
    }

    #expect(counts == [1, 2, 3, 3])
  }

  @Test func aSlowPressStartsAgain() {
    var counter = ClickCounter()
    _ = counter.press(at: Point(x: 10, y: 10), time: start)

    #expect(counter.press(at: Point(x: 10, y: 10), time: start.addingTimeInterval(0.6)) == 1)
  }

  @Test func aPressElsewhereStartsAgain() {
    var counter = ClickCounter()
    _ = counter.press(at: Point(x: 10, y: 10), time: start)

    #expect(counter.press(at: Point(x: 20, y: 10), time: start.addingTimeInterval(0.1)) == 1)
  }
}
