import Foundation
import Testing

@testable import Cookies
@testable import CookiesTestSupport

struct SQLiteCookieStoreTests {
  private let request = StoreHarness.request("https://example.com/")

  @Test func keepsCookiesAcrossReopening() async throws {
    let directory = try TemporaryDirectory()
    let clock = ManualClock()
    let first = try SQLiteCookieStore(url: directory.databaseURL, clock: clock)
    try await first.receive(setCookie: "a=1; Max-Age=600", for: request)
    try await first.receive(setCookie: "b=2", for: request)

    let second = try SQLiteCookieStore(url: directory.databaseURL, clock: clock)
    #expect(try await second.cookieString(for: request) == "a=1; b=2")
  }

  @Test func keepsTheOrderOfCookiesSetInOneInstantAcrossReopening() async throws {
    let directory = try TemporaryDirectory()
    let clock = ManualClock()
    let first = try SQLiteCookieStore(url: directory.databaseURL, clock: clock)
    try await first.receive(setCookie: "z=1", for: request)

    let second = try SQLiteCookieStore(url: directory.databaseURL, clock: clock)
    try await second.receive(setCookie: "a=1", for: request)
    #expect(try await second.cookieString(for: request) == "z=1; a=1")
  }

  @Test func createsMissingFoldersAndMigrates() async throws {
    let directory = try TemporaryDirectory()
    let url = directory.url.appending(path: "nested/folder/Cookies.sqlite")
    let store = try SQLiteCookieStore(url: url)
    #expect(try await store.schemaVersion == SQLiteCookieSchema.migrations.count)
  }

  @Test func refusesADatabaseFromANewerVersion() throws {
    let directory = try TemporaryDirectory()
    let connection = try SQLiteConnection(url: directory.databaseURL)
    try connection.executeScript("PRAGMA user_version = 99")
    #expect(throws: SQLiteError.self) {
      try SQLiteCookieStore(url: directory.databaseURL)
    }
  }
}
