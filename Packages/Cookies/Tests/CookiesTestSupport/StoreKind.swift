import Cookies
import Testing

/// The store implementations the store tests run against, so that both behave the same.
enum StoreKind: CaseIterable, CustomTestStringConvertible, Sendable {
  case inMemory
  case sqlite

  var testDescription: String {
    switch self {
    case .inMemory: "in memory"
    case .sqlite: "SQLite"
    }
  }

  /// A new, empty store of this kind. An SQLite store lives in `directory`.
  func makeStore(
    clock: any CookieClock,
    limits: CookieStoreLimits = CookieStoreLimits(),
    directory: TemporaryDirectory
  ) throws -> any SynchronousCookieStore & ObservableCookieStore {
    switch self {
    case .inMemory:
      InMemoryCookieStore(clock: clock, limits: limits)
    case .sqlite:
      try SQLiteCookieStore(url: directory.databaseURL, clock: clock, limits: limits)
    }
  }
}
