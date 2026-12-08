import BrowserData
import Foundation
import Testing

/// Site icons, kept per host so every page of a site shares one.
struct IconStoreTests {
  let icon = Data([0x89, 0x50, 0x4E, 0x47])
  let newerIcon = Data([0x00, 0x00, 0x01, 0x00])

  @Test(arguments: StoreKind.allCases)
  func `a site has no icon until one is saved`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      let icon = try await store.icon(forPageAt: Examples.swift)

      #expect(icon == nil)
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `every page of a site shares its icon`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      try await store.saveIcon(icon, forPageAt: URL(string: "https://www.swift.org/about/")!)

      #expect(try await store.icon(forPageAt: URL(string: "https://WWW.swift.org/blog/")!) == icon)
      #expect(try await store.icon(forPageAt: Examples.example) == nil)
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `a newer icon replaces the older`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      try await store.saveIcon(icon, forPageAt: Examples.swift)
      try await store.saveIcon(newerIcon, forPageAt: Examples.swift)

      #expect(try await store.icon(forPageAt: Examples.swift) == newerIcon)
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `an address without a host has no icon`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      let file = URL(filePath: "/tmp/page.html")
      try await store.saveIcon(icon, forPageAt: file)

      #expect(try await store.icon(forPageAt: file) == nil)
    }
  }
}
