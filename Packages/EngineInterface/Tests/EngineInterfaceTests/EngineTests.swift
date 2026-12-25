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
  func `an engine has a stable identifier apart from its display name`() {
    let engine: any Engine = RecordingEngine()

    #expect(engine.identifier == "test.EngineInterface.RecordingEngine")
    #expect(engine.identifier != engine.name)
  }

  @Test
  func `an engine may have a symbol, or only its name`() {
    let engines: [any Engine] = [RecordingEngine(symbolName: "record.circle"), RecordingEngine()]

    #expect(engines.map(\.symbolName) == ["record.circle", nil])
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

  @Test
  func `a failed navigation is observable state until the next navigation starts`() throws {
    let recordingPage = RecordingPage()
    let page: any Page = recordingPage
    let url = try #require(URL(string: "https://example.invalid/"))
    let failure = NavigationFailure(reason: .cannotFindHost, url: url, description: "No such host")
    let changes = ChangeCounter()
    #expect(page.lastNavigationFailure == nil)

    withObservationTracking {
      _ = page.lastNavigationFailure
    } onChange: {
      changes.increment()
    }
    page.load(url)
    recordingPage.fail(with: failure)

    #expect(changes.count == 1)
    #expect(page.lastNavigationFailure == failure)
    #expect(page.lastNavigationFailure?.reason == .cannotFindHost)

    page.load(url)
    #expect(page.lastNavigationFailure == nil)
  }
}
