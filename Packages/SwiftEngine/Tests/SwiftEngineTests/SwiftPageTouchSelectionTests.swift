import DisplayList
import Foundation
import Testing
import Typesetting

@testable import SwiftEngine

/// Selecting with touch, as on iOS and iPadOS: a long press selects a word,
/// and handles at the selection's ends move one end while the other stays.
@MainActor
@Suite struct SwiftPageTouchSelectionTests {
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

  @Test func aLongPressSelectsTheWordAndPutsHandlesAtItsEnds() async throws {
    try await load()

    page.selectWord(at: Point(x: 10, y: 5))

    #expect(page.selectedText == "Hello")
    let ends = try #require(page.selectionEnds)
    #expect(ends.start.left == 0)
    #expect(ends.end.left > ends.start.left)
    #expect(ends.start.top == ends.end.top)
    #expect(ends.start.height > 0)
  }

  @Test func draggingTheEndHandleKeepsTheStart() async throws {
    try await load()
    page.selectWord(at: Point(x: 10, y: 5))

    page.moveSelectionEnd(.end, to: Point(x: 30, y: 25))

    #expect(page.selectedText.hasPrefix("Hello"))
    #expect(page.selectedText.count > "Hello".count)
  }

  @Test func draggingTheStartHandleKeepsTheEnd() async throws {
    try await load()
    page.selectWord(at: Point(x: 10, y: 5))
    page.moveSelectionEnd(.end, to: Point(x: 30, y: 25))
    let before = page.selectedText

    page.moveSelectionEnd(.start, to: Point(x: 10, y: 5))

    #expect(page.selectedText.count == before.count - 1)
    #expect(before.hasSuffix(page.selectedText))
  }

  @Test func withNoSelectionThereAreNoHandles() async throws {
    try await load()

    #expect(page.selectionEnds == nil)
  }
}
