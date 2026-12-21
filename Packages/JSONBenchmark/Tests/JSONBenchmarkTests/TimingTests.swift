import Testing

@testable import JSONBenchmark

@Suite struct TimingTests {
  @Test func theMedianOfAnOddCountIsTheMiddleDuration() {
    let timing = Timing(durations: [.milliseconds(5), .milliseconds(1), .milliseconds(3)])

    #expect(timing.median == .milliseconds(3))
    #expect(timing.fastest == .milliseconds(1))
    #expect(timing.slowest == .milliseconds(5))
  }

  @Test func theMedianOfAnEvenCountIsTheMeanOfTheMiddleTwo() {
    let timing = Timing(durations: [
      .milliseconds(4), .milliseconds(1), .milliseconds(2), .seconds(1),
    ])

    #expect(timing.median == .milliseconds(3))
  }

  @Test func millisecondsHaveTwoDecimals() {
    #expect(Timing.milliseconds(.microseconds(1_234_567)) == "1234.57")
    #expect(Timing.milliseconds(.microseconds(1_050)) == "1.05")
  }
}
