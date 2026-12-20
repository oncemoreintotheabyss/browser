import Foundation
import Synchronization
import Testing
import Typesetting

/// The one lock every font daemon call in the process goes through, as
/// another package sees it: public, and one question at a time.
@Suite struct FontDaemonTests {
  @Test func givesTheQuestionsAnswer() {
    #expect(FontDaemon.ask { 42 } == 42)
  }

  @Test func asksOneQuestionAtATime() async {
    let inFlight = Atomic(0)
    let mostInFlight = Atomic(0)

    await withTaskGroup(of: Void.self) { group in
      for _ in 0..<8 {
        group.addTask {
          FontDaemon.ask {
            let now = inFlight.add(1, ordering: .sequentiallyConsistent).newValue
            mostInFlight.max(now, ordering: .sequentiallyConsistent)
            Thread.sleep(forTimeInterval: 0.005)
            inFlight.subtract(1, ordering: .sequentiallyConsistent)
          }
        }
      }
    }

    #expect(mostInFlight.load(ordering: .sequentiallyConsistent) == 1)
  }
}
