import BrowserData
import Foundation
import Testing

/// Page zoom, remembered per site.
struct ZoomStoreTests {
  @Test(arguments: StoreKind.allCases)
  func `a site has no zoom until one is saved`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      let zoom = try await store.zoom(forPageAt: Examples.swift)

      #expect(zoom == nil)
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `every page of a site shares its zoom, and a newer one replaces it`(kind: StoreKind)
    async throws
  {
    try await kind.withStore { store in
      try await store.saveZoom(1.25, forPageAt: Examples.swift)
      try await store.saveZoom(1.5, forPageAt: URL(string: "https://WWW.swift.org/blog/")!)

      #expect(try await store.zoom(forPageAt: Examples.swift) == 1.5)
      #expect(try await store.zoom(forPageAt: Examples.example) == nil)
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `saving a zoom of 1 forgets the site's zoom`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      try await store.saveZoom(2, forPageAt: Examples.swift)
      try await store.saveZoom(1, forPageAt: Examples.swift)

      let zoom = try await store.zoom(forPageAt: Examples.swift)
      #expect(zoom == nil)
    }
  }
}
