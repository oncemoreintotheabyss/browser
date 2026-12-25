import EngineInterface
import Foundation
import Testing

@testable import WebKitEngine

/// A text file's place in the window: clear of the title bar and the sides.
@MainActor
struct WebKitTextFileTests {
  let page = WebKitPage()

  @Test(arguments: ["notes.txt", "data.json"])
  func `a text file starts below the title bar, with margins at the sides`(
    name: String
  ) async throws {
    page.topInset = 32
    page.load(Fixture.file(named: name))

    #expect(await textBox(is: ["top": 32, "left": 16]))
  }

  @Test
  func `the text scrolls all the way up, under the title bar`() async throws {
    page.topInset = 32
    page.load(Fixture.file(named: "notes.txt"))
    #expect(await textBox(is: ["top": 32, "left": 16]))

    _ = await page.callScript("scrollTo(0, 32);", [:])

    #expect(await textBox(is: ["top": 0, "left": 16]))
  }

  @Test
  func `a text file already showing follows the title bar`() async throws {
    page.load(Fixture.file(named: "notes.txt"))
    #expect(await textBox(is: ["top": 16, "left": 16]))

    page.topInset = 40

    #expect(await textBox(is: ["top": 40, "left": 16]))
  }

  @Test
  func `zooming a text file leaves room for the same title bar`() async throws {
    page.topInset = 32
    page.load(Fixture.file(named: "notes.txt"))
    #expect(await textBox(is: ["top": 32, "left": 16]))

    page.zoom = 2

    #expect(await padding(is: "16px"))
  }

  @Test
  func `a web page keeps its own layout`() async throws {
    page.topInset = 32
    page.load(Fixture.first.url)
    try await wait { page.title == Fixture.first.title && !page.isLoading }
    try await Task.sleep(for: .milliseconds(200))

    #expect(await padding(is: ""))
  }

  /// Whether the text's box comes to be where `expected` says, in points
  /// from the view's top left corner.
  private func textBox(is expected: [String: Int]) async -> Bool {
    await becomes(expected) {
      await page.callScript(
        """
        const box = document.querySelector('pre').getBoundingClientRect();
        return {top: Math.round(box.top), left: Math.round(box.left)};
        """, [:]) as? [String: Int]
    }
  }

  /// Whether the document's own top padding comes to be `expected`.
  private func padding(is expected: String) async -> Bool {
    await becomes(expected) {
      await page.callScript("return document.body.style.paddingTop;", [:]) as? String
    }
  }

  private func becomes<Value: Equatable>(
    _ expected: Value, _ value: () async -> Value?
  ) async -> Bool {
    let deadline = ContinuousClock.now + .seconds(5)
    while ContinuousClock.now < deadline {
      if await value() == expected { return true }
      try? await Task.sleep(for: .milliseconds(20))
    }
    return false
  }
}
