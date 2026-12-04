import Foundation
import Testing

@testable import BrowserData

struct SQLiteBrowserDataStoreTests {
  let directory: TemporaryDirectory

  init() throws {
    directory = try TemporaryDirectory()
  }

  @Test
  func `what one store wrote, the next store on the same file reads`() async throws {
    let first = try SQLiteBrowserDataStore(url: directory.databaseURL)
    try await first.recordVisit(url: Examples.swift, title: "Swift", at: Examples.time(0))

    let second = try SQLiteBrowserDataStore(url: directory.databaseURL)

    #expect(try await second.recentVisits(limit: 10).map(\.url) == [Examples.swift])
  }

  @Test
  func `a new database gets every migration`() async throws {
    let store = try SQLiteBrowserDataStore(url: directory.databaseURL)

    #expect(try await store.schemaVersion == SQLiteSchema.migrations.count)
  }

  @Test
  func `missing folders on the way to the file are made`() async throws {
    let url = directory.url.appending(path: "Nested/Folders/BrowserData.sqlite")

    _ = try SQLiteBrowserDataStore(url: url)

    #expect(FileManager.default.fileExists(atPath: url.path(percentEncoded: false)))
  }

  @Test
  func `a database from a newer version is refused, not damaged`() throws {
    let connection = try SQLiteConnection(url: directory.databaseURL)
    try connection.executeScript("PRAGMA user_version = 9999")

    #expect(throws: SQLiteError.self) {
      try SQLiteBrowserDataStore(url: directory.databaseURL)
    }
  }
}
