import BrowserData
import Foundation
import Testing

/// Which page actions are on, remembered per page.
struct PageActionStoreTests {
  @Test(arguments: StoreKind.allCases)
  func `no page has an action on until one is turned on`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      let actions = try await store.pageActions()

      #expect(actions.isEmpty)
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `each page keeps its own actions`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      try await store.setPageAction("flag", isOn: true, forPageAt: Examples.swift)
      try await store.setPageAction("readerMode", isOn: true, forPageAt: Examples.swift)
      try await store.setPageAction("flag", isOn: true, forPageAt: Examples.example)

      #expect(
        try await store.pageActions() == [
          Examples.swift: ["flag", "readerMode"],
          Examples.example: ["flag"],
        ])
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `two addresses on one site are two pages`(kind: StoreKind) async throws {
    let blog = URL(string: "https://www.swift.org/blog/?page=2")!
    try await kind.withStore { store in
      try await store.setPageAction("flag", isOn: true, forPageAt: blog)

      #expect(try await store.pageActions() == [blog: ["flag"]])
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `turning an action on or off twice is the same as once`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      try await store.setPageAction("flag", isOn: true, forPageAt: Examples.swift)
      try await store.setPageAction("flag", isOn: true, forPageAt: Examples.swift)
      #expect(try await store.pageActions() == [Examples.swift: ["flag"]])

      try await store.setPageAction("flag", isOn: false, forPageAt: Examples.swift)
      try await store.setPageAction("flag", isOn: false, forPageAt: Examples.swift)
      #expect(try await store.pageActions() == [:])
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `clearing history keeps the actions`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      try await store.recordVisit(url: Examples.swift, title: "Swift", at: .now)
      try await store.setPageAction("flag", isOn: true, forPageAt: Examples.swift)

      try await store.deleteAllVisits()

      #expect(try await store.pageActions() == [Examples.swift: ["flag"]])
    }
  }
}
