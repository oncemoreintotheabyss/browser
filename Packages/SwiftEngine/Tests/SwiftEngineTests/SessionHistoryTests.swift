import Testing
import WebURL

@testable import SwiftEngine

@Suite struct SessionHistoryTests {
  private let first = WebURL("https://example.test/first.html")!
  private let second = WebURL("https://example.test/second.html")!
  private let third = WebURL("https://example.test/third.html")!

  @Test func startsEmpty() {
    let history = SessionHistory()
    #expect(history.current == nil)
    #expect(!history.canGoBack && !history.canGoForward)
    #expect(history.previousIndex == nil && history.nextIndex == nil)
  }

  @Test func pushingMakesTheNewEntryCurrent() {
    var history = SessionHistory()
    history.push(first)
    history.push(second)
    #expect(history.current == second)
    #expect(history.canGoBack && !history.canGoForward)
    #expect(history.previousIndex == 0)
  }

  @Test func movingBackAndForwardKeepsTheEntries() {
    var history = SessionHistory()
    history.push(first)
    history.push(second)
    history.move(to: 0, url: first)
    #expect(history.current == first)
    #expect(!history.canGoBack && history.canGoForward)
    #expect(history.nextIndex == 1)
    history.move(to: 1, url: second)
    #expect(history.current == second)
  }

  @Test func pushingAfterGoingBackDropsTheForwardEntries() {
    var history = SessionHistory()
    history.push(first)
    history.push(second)
    history.move(to: 0, url: first)
    history.push(third)
    #expect(history.entries == [first, third])
    #expect(!history.canGoForward)
  }

  @Test func movingRecordsWhereTheEntryEndedUp() {
    var history = SessionHistory()
    history.push(first)
    history.push(second)
    history.move(to: 0, url: third)
    #expect(history.entries == [third, second])
  }

  @Test func replacingChangesOnlyTheCurrentEntry() {
    var history = SessionHistory()
    history.push(first)
    history.push(second)
    history.replaceCurrent(with: third)
    #expect(history.entries == [first, third])
    #expect(history.current == third)
  }

  @Test func replacingAnEmptyHistoryPushes() {
    var history = SessionHistory()
    history.replaceCurrent(with: first)
    #expect(history.entries == [first])
  }
}
