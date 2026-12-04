import Testing

@testable import Images

@Suite struct AnimationTimelineTests {
  let timeline = AnimationTimeline(
    frameDurations: [.milliseconds(100), .milliseconds(50), .milliseconds(200)],
    repetition: .times(2)
  )

  @Test func delaysOfTenMillisecondsOrLessBecomeOneHundred() {
    let clamped = AnimationTimeline(
      frameDurations: [.zero, .milliseconds(10), .milliseconds(11), .milliseconds(20)],
      repetition: .forever
    )
    let expected: [Duration] = [
      .milliseconds(100), .milliseconds(100), .milliseconds(11), .milliseconds(20),
    ]
    #expect(clamped.frameDurations == expected)
  }

  @Test func cycleDuration() {
    #expect(timeline.cycleDuration == .milliseconds(350))
  }

  @Test(arguments: [
    (0, 0), (99, 0), (100, 1), (149, 1), (150, 2), (349, 2), (350, 0), (500, 2), (699, 2),
  ])
  func frameAtAMoment(_ milliseconds: Int, _ index: Int) {
    #expect(timeline.frameIndex(at: .milliseconds(milliseconds)) == index)
  }

  @Test func finishedAnimationsShowTheirLastFrame() {
    #expect(!timeline.isFinished(at: .milliseconds(699)))
    #expect(timeline.isFinished(at: .milliseconds(700)))
    #expect(timeline.frameIndex(at: .seconds(10)) == 2)
  }

  @Test func foreverNeverFinishes() {
    let forever = AnimationTimeline(frameDurations: [.milliseconds(100)], repetition: .forever)
    #expect(!forever.isFinished(at: .seconds(1_000_000)))
  }

  @Test func beforeTheStartIsTheFirstFrame() {
    #expect(timeline.frameIndex(at: .milliseconds(-5)) == 0)
  }
}
