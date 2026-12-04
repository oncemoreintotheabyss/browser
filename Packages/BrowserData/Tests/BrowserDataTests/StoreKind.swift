import BrowserData
import Foundation
import Testing

/// The store implementations every store test runs against, so that both
/// behave the same.
enum StoreKind: CaseIterable, CustomTestStringConvertible, Sendable {
  case inMemory
  case sqlite

  var testDescription: String {
    switch self {
    case .inMemory: "in memory"
    case .sqlite: "SQLite"
    }
  }

  /// Makes a new, empty store of this kind and runs `body` with it. An SQLite
  /// store lives in a temporary folder that is removed afterwards.
  func withStore(_ body: (any BrowserDataStore) async throws -> Void) async throws {
    switch self {
    case .inMemory:
      try await body(InMemoryBrowserDataStore())
    case .sqlite:
      let directory = try TemporaryDirectory()
      try await body(SQLiteBrowserDataStore(url: directory.databaseURL))
      withExtendedLifetime(directory) {}
    }
  }
}
