import Testing
import WebURL

@testable import SwiftEngine

@Suite struct SessionHistoryTests {
  private let first = WebURL("https://example.test/first.html")!
  private let second = WebURL("https://example.test/second.html")!
  private let third = WebURL("https://example.test/third.html")!
  private let secondAtFragment = WebURL("https://example.test/second.html#middle")!

  @Test func startsEmpty() {
    let history = SessionHistory()
    #expect(history.current == nil)
    #expect(!history.canGoBack && !history.canGoForward)
    #expect(history.previousIndex == nil && history.nextIndex == nil)
  }

  @Test func pushingMakesTheNewEntryCurrent() {
    var history = SessionHistory()
    history.push(first, document: 1)
    history.push(second, document: 2)
    #expect(history.current == SessionHistoryEntry(url: second, document: 2))
    #expect(history.canGoBack && !history.canGoForward)
    #expect(history.previousIndex == 0)
  }

  @Test func movingBackAndForwardKeepsTheEntries() {
    var history = SessionHistory()
    history.push(first, document: 1)
    history.push(second, document: 2)
    history.move(to: 0, url: first, document: 3)
    #expect(history.current?.url == first)
    #expect(!history.canGoBack && history.canGoForward)
    #expect(history.nextIndex == 1)
    history.move(to: 1, url: second, document: 4)
    #expect(history.current?.url == second)
  }

  @Test func pushingAfterGoingBackDropsTheForwardEntries() {
    var history = SessionHistory()
    history.push(first, document: 1)
    history.push(second, document: 2)
    history.move(to: 0, url: first, document: 3)
    history.push(third, document: 4)
    #expect(history.entries.map(\.url) == [first, third])
    #expect(!history.canGoForward)
  }

  @Test func movingRecordsWhereTheEntryEndedUp() {
    var history = SessionHistory()
    history.push(first, document: 1)
    history.push(second, document: 2)
    history.move(to: 0, url: third, document: 3)
    #expect(history.entries.map(\.url) == [third, second])
  }

  @Test func replacingChangesOnlyTheCurrentEntry() {
    var history = SessionHistory()
    history.push(first, document: 1)
    history.push(second, document: 2)
    history.replaceCurrent(with: third, document: 3)
    #expect(history.entries.map(\.url) == [first, third])
    #expect(history.current == SessionHistoryEntry(url: third, document: 3))
  }

  @Test func replacingAnEmptyHistoryPushes() {
    var history = SessionHistory()
    history.replaceCurrent(with: first, document: 1)
    #expect(history.entries.map(\.url) == [first])
  }

  @Test func theScrollPositionIsSavedInTheCurrentEntry() {
    var history = SessionHistory()
    history.push(first, document: 1)
    history.push(second, document: 2)
    history.saveScrollPosition(120)
    #expect(history.entries.map(\.scrollPosition) == [nil, 120])
  }

  @Test func savingWithNoEntryDoesNothing() {
    var history = SessionHistory()
    history.saveScrollPosition(120)
    #expect(history.entries.isEmpty)
  }

  @Test func aNewDocumentForAnEntryIsSharedWithTheEntriesOfTheOldOne() {
    var history = SessionHistory()
    history.push(second, document: 1)
    history.push(secondAtFragment, document: 1)
    history.push(third, document: 2)
    history.move(to: 1, url: secondAtFragment, document: 3)
    #expect(history.entries.map(\.document) == [3, 3, 2])
    history.replaceCurrent(with: secondAtFragment, document: 4)
    #expect(history.entries.map(\.document) == [4, 4, 2])
  }
}
