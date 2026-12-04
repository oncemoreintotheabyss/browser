import BrowserData
import Foundation
import Testing

struct HistoryStoreTests {
  @Test(arguments: StoreKind.allCases)
  func `a recorded visit is the most recent`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      try await store.recordVisit(url: Examples.example, title: "Example", at: Examples.time(0))
      let visit = try await store.recordVisit(
        url: Examples.swift, title: "Swift", at: Examples.time(1))

      let recent = try await store.recentVisits(limit: 10)

      #expect(recent.map(\.url) == [Examples.swift, Examples.example])
      #expect(recent.first == visit)
      #expect(visit.title == "Swift")
      #expect(visit.visitedAt == Examples.time(1))
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `recent visits stop at the limit`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      for second in 0..<5 {
        try await store.recordVisit(url: Examples.example, title: "", at: Examples.time(second))
      }

      let recent = try await store.recentVisits(limit: 2)

      #expect(recent.map(\.visitedAt) == [Examples.time(4), Examples.time(3)])
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `a title that arrives later names every visit to the page`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      try await store.recordVisit(url: Examples.swift, title: "Swift", at: Examples.time(0))
      try await store.recordVisit(url: Examples.swift, title: "", at: Examples.time(1))
      try await store.updateTitle("Swift Documentation", for: Examples.swift)

      let recent = try await store.recentVisits(limit: 10)

      #expect(recent.map(\.title) == ["Swift Documentation", "Swift Documentation"])
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `visits are found by text in their title or URL, ignoring case`(kind: StoreKind) async throws
  {
    try await kind.withStore { store in
      try await store.recordVisit(url: Examples.swift, title: "Documentation", at: Examples.time(0))
      try await store.recordVisit(
        url: Examples.github, title: "swiftlang/swift", at: Examples.time(1))
      try await store.recordVisit(
        url: Examples.example, title: "Example Domain", at: Examples.time(2))

      let byTitle = try await store.visits(matching: "DOMAIN", limit: 10)
      let byURL = try await store.visits(matching: "swift", limit: 10)
      let short = try await store.visits(matching: "ex", limit: 10)

      #expect(byTitle.map(\.url) == [Examples.example])
      #expect(byURL.map(\.url) == [Examples.github, Examples.swift])
      #expect(short.map(\.url) == [Examples.example])
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `the most visited pages come first`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      try await store.recordVisit(url: Examples.example, title: "Example", at: Examples.time(0))
      try await store.recordVisit(url: Examples.swift, title: "Swift", at: Examples.time(1))
      try await store.recordVisit(url: Examples.swift, title: "Swift", at: Examples.time(2))

      let pages = try await store.mostVisitedPages(limit: 10)

      #expect(pages.map(\.url) == [Examples.swift, Examples.example])
      #expect(pages.map(\.visitCount) == [2, 1])
      #expect(pages.first?.lastVisitedAt == Examples.time(2))
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `suggestions put addresses that start with the text first`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      try await store.recordVisit(
        url: Examples.github, title: "swiftlang/swift", at: Examples.time(0))
      try await store.recordVisit(
        url: Examples.github, title: "swiftlang/swift", at: Examples.time(1))
      try await store.recordVisit(url: Examples.swift, title: "Swift", at: Examples.time(2))

      let swift = try await store.suggestedPages(matching: "swi", limit: 10)
      let www = try await store.suggestedPages(matching: "www.swift.org", limit: 10)
      let scheme = try await store.suggestedPages(matching: "https://git", limit: 10)

      #expect(swift.map(\.url) == [Examples.swift, Examples.github])
      #expect(www.map(\.url) == [Examples.swift])
      #expect(scheme.map(\.url) == [Examples.github])
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `suggestions within a group follow visit count`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      try await store.recordVisit(url: Examples.example, title: "Example", at: Examples.time(0))
      try await store.recordVisit(
        url: Examples.wikipedia, title: "Web browser", at: Examples.time(1))
      try await store.recordVisit(url: Examples.example, title: "Example", at: Examples.time(2))

      let pages = try await store.suggestedPages(matching: "e", limit: 10)

      #expect(pages.map(\.url) == [Examples.example, Examples.wikipedia])
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `empty text suggests nothing`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      try await store.recordVisit(url: Examples.example, title: "Example", at: Examples.time(0))

      #expect(try await store.suggestedPages(matching: " ", limit: 10).isEmpty)
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `text with search syntax in it is matched literally`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      let url = try #require(URL(string: "https://example.com/?q=%22a%25b_c%22"))
      try await store.recordVisit(url: url, title: "\"quoted\" 100%_done", at: Examples.time(0))
      try await store.recordVisit(url: Examples.example, title: "100 done", at: Examples.time(1))

      let quoted = try await store.suggestedPages(matching: "\"quoted\"", limit: 10)
      let percent = try await store.visits(matching: "0%_", limit: 10)

      #expect(quoted.map(\.url) == [url])
      #expect(percent.map(\.url) == [url])
    }
  }
}
