import BrowserData
import Foundation
import Testing

struct HistoryDeletionTests {
  @Test(arguments: StoreKind.allCases)
  func `deleting a visit keeps the page's other visits`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      let first = try await store.recordVisit(
        url: Examples.swift, title: "Swift", at: Examples.time(0))
      try await store.recordVisit(url: Examples.swift, title: "Swift", at: Examples.time(1))
      let last = try await store.recordVisit(
        url: Examples.swift, title: "Swift", at: Examples.time(2))

      try await store.deleteVisit(id: first.id)
      try await store.deleteVisit(id: last.id)

      let pages = try await store.mostVisitedPages(limit: 10)
      #expect(try await store.recentVisits(limit: 10).map(\.visitedAt) == [Examples.time(1)])
      #expect(pages.map(\.visitCount) == [1])
      #expect(pages.map(\.lastVisitedAt) == [Examples.time(1)])
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `deleting a page's last visit forgets the page`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      let visit = try await store.recordVisit(
        url: Examples.swift, title: "Swift", at: Examples.time(0))

      try await store.deleteVisit(id: visit.id)

      #expect(try await store.mostVisitedPages(limit: 10).isEmpty)
      #expect(try await store.suggestedPages(matching: "swift", limit: 10).isEmpty)
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `deleting a range forgets only the visits inside it`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      for second in 0..<4 {
        try await store.recordVisit(url: Examples.example, title: "", at: Examples.time(second))
      }
      try await store.recordVisit(url: Examples.swift, title: "Swift", at: Examples.time(2))

      try await store.deleteVisits(in: Examples.time(1)..<Examples.time(3))

      let recent = try await store.recentVisits(limit: 10)
      #expect(recent.map(\.visitedAt) == [Examples.time(3), Examples.time(0)])
      #expect(try await store.mostVisitedPages(limit: 10).map(\.visitCount) == [2])
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `clearing history forgets everything`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      try await store.recordVisit(url: Examples.example, title: "", at: Examples.time(0))
      try await store.recordVisit(url: Examples.swift, title: "Swift", at: Examples.time(1))

      try await store.deleteAllVisits()

      #expect(try await store.recentVisits(limit: 10).isEmpty)
      #expect(try await store.mostVisitedPages(limit: 10).isEmpty)
      #expect(try await store.suggestedPages(matching: "swift", limit: 10).isEmpty)
    }
  }
}
