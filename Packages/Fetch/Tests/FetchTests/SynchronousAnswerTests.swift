import ScriptEngineInterface
import Testing

@testable import WPTPageFetching

/// A synchronous request's wait for its answer is bounded, so one that never comes fails its
/// page instead of blocking the main thread, and every page run with it, for good (#2439).
@Suite struct SynchronousAnswerTests {
  @Test func anAnswerGivenInTimeIsReturned() {
    let answer = SynchronousAnswer()
    answer.give(ResourceResponse(status: 200, urlList: ["https://a.test/"]))

    #expect(answer.wait(timeout: .milliseconds(10))?.status == 200)
  }

  @Test func noAnswerInTimeIsANetworkError() {
    let answer = SynchronousAnswer()

    #expect(answer.wait(timeout: .milliseconds(10)) == nil)
  }
}
