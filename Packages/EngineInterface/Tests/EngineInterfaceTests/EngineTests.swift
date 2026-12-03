import EngineInterface
import Foundation
import Observation
import Testing

@MainActor
struct EngineTests {
  @Test
  func `the app can hold several engines and read their names`() {
    let engines: [any Engine] = [RecordingEngine(), RecordingEngine()]

    #expect(engines.map(\.name) == ["Recording", "Recording"])
  }

  @Test
  func `each page an engine makes is independent`() throws {
    let engine: any Engine = RecordingEngine()
    let first = engine.makePage()
    let second = engine.makePage()

    first.load(try #require(URL(string: "https://example.com/")))

    #expect(first.currentURL?.absoluteString == "https://example.com/")
    #expect(second.currentURL == nil)
  }

  @Test
  func `page state is observable through the protocol`() throws {
    let page: any Page = RecordingEngine().makePage()
    let changes = ChangeCounter()

    withObservationTracking {
      _ = page.title
    } onChange: {
      changes.increment()
    }
    page.load(try #require(URL(string: "https://example.com/")))

    #expect(changes.count == 1)
    #expect(page.title == "example.com")
  }
}
