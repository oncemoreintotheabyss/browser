import BrowserData
import Foundation
import Testing

/// Clearing history also drops the icons of sites it no longer mentions.
struct IconPruningTests {
  let icon = Data([0x89, 0x50, 0x4E, 0x47])
  let now = Date(timeIntervalSince1970: 1_800_000_000)

  @Test(arguments: StoreKind.allCases)
  func `clearing all history keeps only the icons of bookmarked sites`(kind: StoreKind)
    async throws
  {
    try await kind.withStore { store in
      _ = try await store.recordVisit(url: Examples.swift, title: "Swift", at: now)
      _ = try await store.recordVisit(url: Examples.github, title: "GitHub", at: now)
      _ = try await store.addBookmark(url: Examples.github, title: "GitHub")
      try await store.saveIcon(icon, forPageAt: Examples.swift)
      try await store.saveIcon(icon, forPageAt: Examples.github)

      try await store.deleteAllVisits()

      #expect(try await store.icon(forPageAt: Examples.swift) == nil)
      #expect(try await store.icon(forPageAt: Examples.github) == icon)
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `clearing a stretch of history keeps the icons of sites visited outside it`(
    kind: StoreKind
  ) async throws {
    try await kind.withStore { store in
      let earlier = now.addingTimeInterval(-7200)
      _ = try await store.recordVisit(url: Examples.swift, title: "Swift", at: earlier)
      _ = try await store.recordVisit(url: Examples.example, title: "Example", at: now)
      try await store.saveIcon(icon, forPageAt: Examples.swift)
      try await store.saveIcon(icon, forPageAt: Examples.example)

      try await store.deleteVisits(in: now.addingTimeInterval(-60)..<now.addingTimeInterval(60))

      #expect(try await store.icon(forPageAt: Examples.swift) == icon)
      #expect(try await store.icon(forPageAt: Examples.example) == nil)
    }
  }
}
