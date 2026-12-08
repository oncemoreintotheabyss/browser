import DisplayList
import Foundation
import Testing
import Typesetting

@testable import SwiftEngine

/// Selecting text in `selection.html` the way the content view does:
/// presses with a click count, drags, Shift, Select All, and Copy. See
/// `PageTextTests` for where its lines are.
@MainActor
@Suite struct SwiftPageSelectionTests {
  private let page = SwiftPage(
    fetcher: DocumentFetcher(transport: FixtureTransport()),
    textMeasurer: FixedWidthTextMeasurer()
  )

  /// Sized as the content view sizes it, before anything loads.
  init() {
    page.viewportDidChange(to: Size(width: 800, height: 600), scale: 1)
  }

  private func load() async throws {
    page.load(URL(string: FixtureTransport.url("selection.html").serialized)!)
    try await wait { !page.isLoading }
  }

  @Test func aDragSelectsFromThePressToThePointer() async throws {
    try await load()
    page.pressSelection(at: Point(x: 10, y: 5), clickCount: 1, extending: false)
    page.dragSelection(to: Point(x: 30, y: 25))

    #expect(page.selectedText == "ello wor")
  }

  @Test func aDragBackwardsSelectsTheSameText() async throws {
    try await load()
    page.pressSelection(at: Point(x: 30, y: 25), clickCount: 1, extending: false)
    page.dragSelection(to: Point(x: 10, y: 5))

    #expect(page.selectedText == "ello wor")
    #expect(page.selection?.direction(in: try #require(page.rendered).text.dom) == .backwards)
  }

  @Test func aClickSelectsNothing() async throws {
    try await load()
    page.pressSelection(at: Point(x: 10, y: 5), clickCount: 1, extending: false)

    #expect(page.selection?.isCollapsed == true)
    #expect(page.selectedText.isEmpty)
  }

  @Test func aDoubleClickSelectsAWordAndADragGrowsItByWords() async throws {
    try await load()
    page.pressSelection(at: Point(x: 12, y: 25), clickCount: 2, extending: false)
    #expect(page.selectedText == "world")

    page.dragSelection(to: Point(x: 12, y: 45))
    #expect(page.selectedText == "world, again")
  }

  @Test func aTripleClickSelectsAParagraph() async throws {
    try await load()
    page.pressSelection(at: Point(x: 12, y: 105), clickCount: 3, extending: false)

    #expect(page.selectedText == "Second para")
  }

  @Test func shiftExtendsFromTheAnchor() async throws {
    try await load()
    page.pressSelection(at: Point(x: 10, y: 5), clickCount: 1, extending: false)
    page.pressSelection(at: Point(x: 20, y: 85), clickCount: 1, extending: true)

    #expect(page.selectedText == "ello world, again\nSe")
  }

  @Test func selectAllSelectsTheWholeDocument() async throws {
    try await load()
    page.selectAll()

    #expect(page.selectedText.hasPrefix("Hello world, again\nSecond para\none\ntwo\n"))
  }

  @Test func theSelectionIsPaintedInTheSelectionColor() async throws {
    try await load()
    page.selectionColor = Color(red: 0, green: 1, blue: 0)
    page.pressSelection(at: Point(x: 10, y: 5), clickCount: 1, extending: false)
    page.dragSelection(to: Point(x: 30, y: 5))

    let highlight = Command.fillRectangle(
      rectangle: Rectangle(left: 10, top: 0, width: 20, height: 20), color: page.selectionColor)
    try await wait { page.rendered?.displayList.commands.contains(highlight) == true }
  }

  @Test func aNewDocumentDropsTheSelection() async throws {
    try await load()
    page.selectAll()
    page.load(URL(string: FixtureTransport.url("first.html").serialized)!)
    try await wait { !page.isLoading && page.title == "The first page" }

    #expect(page.selection == nil)
  }
}
