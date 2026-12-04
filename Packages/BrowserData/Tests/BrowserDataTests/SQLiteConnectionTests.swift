import Foundation
import Testing

@testable import BrowserData

struct SQLiteConnectionTests {
  let directory: TemporaryDirectory
  let connection: SQLiteConnection

  init() throws {
    directory = try TemporaryDirectory()
    connection = try SQLiteConnection(url: directory.databaseURL)
  }

  @Test
  func `values of every storage class come back as they went in`() throws {
    try connection.executeScript("CREATE TABLE t (i INTEGER, r REAL, s TEXT, b BLOB, n TEXT)")
    let values: [SQLiteValue] = [
      .integer(42), .real(1.5), .text("héllo"), .blob(Data([0, 1, 2])), .null,
    ]

    try connection.execute("INSERT INTO t VALUES (?, ?, ?, ?, ?)", values)
    let rows = try connection.query("SELECT * FROM t")

    #expect(rows.map(\.values) == [values])
  }

  @Test
  func `a transaction that throws leaves nothing behind`() throws {
    try connection.executeScript("CREATE TABLE t (i INTEGER)")

    #expect(throws: SQLiteError.self) {
      try connection.transaction {
        try connection.execute("INSERT INTO t VALUES (1)")
        try connection.execute("INSERT INTO missing VALUES (1)")
      }
    }

    #expect(try connection.query("SELECT * FROM t").isEmpty)
  }

  @Test
  func `the system SQLite has the FTS5 trigram tokenizer for substring search`() throws {
    try connection.executeScript(
      """
      CREATE VIRTUAL TABLE t USING fts5(a, tokenize = 'trigram');
      INSERT INTO t VALUES ('Hello World');
      """
    )

    let rows = try connection.query("SELECT a FROM t WHERE t MATCH ?", [.text("\"LO WO\"")])

    #expect(rows.map { $0.text(at: 0) } == ["Hello World"])
  }

  @Test
  func `a bad statement throws SQLite's message`() throws {
    let error = #expect(throws: SQLiteError.self) {
      try connection.execute("SELEKT 1")
    }

    #expect(error?.message.contains("syntax error") == true)
  }
}
