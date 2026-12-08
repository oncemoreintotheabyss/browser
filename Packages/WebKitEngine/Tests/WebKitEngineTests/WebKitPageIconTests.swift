import EngineInterface
import Foundation
import Testing
import WebKitEngine

/// A WebKit page finds its document's icons and fetches the best one.
@MainActor
struct WebKitPageIconTests {
  let page: any Page = WebKitEngine().makePage()

  @Test
  func `the smallest icon at least the preferred size is fetched`() async throws {
    page.load(Fixture.icons.url)
    try await wait { page.icon != nil }

    let icon = try #require(page.icon)
    let expected = Fixture.file(named: "icon-64.png")
    #expect(icon.url == expected)
    #expect(icon.data == (try Data(contentsOf: expected)))
  }

  @Test
  func `a page with no icon that loads has none`() async throws {
    page.load(Fixture.icons.url)
    try await wait { page.icon != nil }

    page.load(Fixture.first.url)
    try await wait { page.title == Fixture.first.title && !page.isLoading }
    try await wait { page.icon == nil }

    #expect(page.icon == nil)
  }
}
