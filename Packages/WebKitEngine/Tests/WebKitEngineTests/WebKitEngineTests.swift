import EngineInterface
import Foundation
import Testing
import WebKitEngine

@MainActor
struct WebKitEngineTests {
  let page: any Page = WebKitEngine().makePage()

  @Test
  func `the engine is named WebKit`() {
    let engine: any Engine = WebKitEngine()

    #expect(engine.name == "WebKit")
  }

  @Test
  func `a new page is empty`() {
    #expect(page.currentURL == nil)
    #expect(page.title.isEmpty)
    #expect(!page.isLoading)
    #expect(!page.canGoBack)
    #expect(!page.canGoForward)
  }

  @Test
  func `loading a URL updates the URL and title`() async throws {
    page.load(Fixture.first.url)
    try await wait { page.title == Fixture.first.title }

    #expect(page.currentURL == Fixture.first.url)
    #expect(page.title == Fixture.first.title)
    try await wait { !page.isLoading }
    #expect(page.estimatedProgress == 1.0)
  }

  @Test
  func `going back and forward moves through the history`() async throws {
    page.load(Fixture.first.url)
    try await wait { page.title == Fixture.first.title && !page.isLoading }
    #expect(!page.canGoBack)

    page.load(Fixture.second.url)
    try await wait { page.title == Fixture.second.title && !page.isLoading }
    #expect(page.canGoBack)
    #expect(!page.canGoForward)

    page.goBack()
    try await wait { page.title == Fixture.first.title && !page.isLoading }
    #expect(!page.canGoBack)
    #expect(page.canGoForward)

    page.goForward()
    try await wait { page.title == Fixture.second.title && !page.isLoading }
    #expect(page.canGoBack)
    #expect(!page.canGoForward)
  }

  @Test
  func `observers are told when the history gains an entry`() async throws {
    let changes = ChangeCounter()
    withObservationTracking {
      _ = page.canGoBack
    } onChange: {
      changes.increment()
    }

    page.load(Fixture.first.url)
    try await wait { page.title == Fixture.first.title && !page.isLoading }
    page.load(Fixture.second.url)
    try await wait { page.canGoBack }

    #expect(changes.count == 1)
  }

  @Test
  func `going back with no history does nothing`() {
    page.goBack()
    page.goForward()

    #expect(page.currentURL == nil)
    #expect(!page.isLoading)
  }

  @Test
  func `reloading loads the same page again`() async throws {
    page.load(Fixture.first.url)
    try await wait { page.title == Fixture.first.title && !page.isLoading }

    page.reload()
    #expect(page.isLoading)
    try await wait { !page.isLoading }

    #expect(page.title == Fixture.first.title)
    #expect(!page.canGoBack)
  }
}
