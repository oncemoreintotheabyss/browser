import Testing

@testable import WPTTestharness

@MainActor
@Suite struct PageClockOffsetTests {
  @Test func eachWaitTakesAwayOnlyItsWholeMilliseconds() {
    let offset = PageClockOffset()

    offset.waitedForNetwork(.microseconds(1_500_600))
    offset.waitedForNetwork(.microseconds(1_500_600))

    // The page's clock reads whole milliseconds, so a second wait of 1500.6 ms moves it back
    // by 1500: taking 1501 would let a page see less time pass than its timers waited.
    #expect(offset.milliseconds == -3000)
  }

  @Test func timersSkippedMoveTheClockAhead() {
    let offset = PageClockOffset()

    offset.waitedForNetwork(.milliseconds(200))
    offset.timersSkipped(to: 1000)

    #expect(offset.milliseconds == 800)
  }
}
