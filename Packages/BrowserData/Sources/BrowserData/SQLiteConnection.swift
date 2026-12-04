import Foundation
import SQLite3

/// One open connection to an SQLite database file, used through the system's
/// SQLite library.
///
/// Not thread-safe and not `Sendable`: exactly one actor owns a connection
/// and makes every call on it, which is what SQLite's multi-thread mode asks.
final class SQLiteConnection {
  /// Tells SQLite to copy bound text and blobs before `bind` returns.
  private static let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

  private let handle: OpaquePointer

  /// Opens the database at `url`, creating the file if it does not exist.
  init(url: URL) throws {
    var handle: OpaquePointer?
    let flags = SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_NOMUTEX
    let result = sqlite3_open_v2(url.path(percentEncoded: false), &handle, flags, nil)
    guard result == SQLITE_OK, let handle else {
      let message = handle.map { String(cString: sqlite3_errmsg($0)) } ?? "cannot open database"
      sqlite3_close_v2(handle)
      throw SQLiteError(code: result, message: message)
    }

    self.handle = handle
    sqlite3_extended_result_codes(handle, 1)
  }

  deinit {
    sqlite3_close_v2(handle)
  }

  /// The row ID of the last row inserted on this connection.
  var lastInsertedRowID: Int64 {
    sqlite3_last_insert_rowid(handle)
  }

  /// Runs one or more statements that take no values and return no rows.
  func executeScript(_ sql: String) throws {
    try check(sqlite3_exec(handle, sql, nil, nil, nil))
  }

  /// Runs one statement, binding `values` to its `?` parameters in order.
  func execute(_ sql: String, _ values: [SQLiteValue] = []) throws {
    _ = try query(sql, values)
  }

  /// Runs one statement, binding `values` to its `?` parameters in order,
  /// and returns every row it produced.
  func query(_ sql: String, _ values: [SQLiteValue] = []) throws -> [SQLiteRow] {
    let statement = try prepare(sql)
    defer { sqlite3_finalize(statement) }

    for (offset, value) in values.enumerated() {
      try bind(value, at: Int32(offset + 1), in: statement)
    }

    var rows: [SQLiteRow] = []
    while true {
      let result = sqlite3_step(statement)
      guard result == SQLITE_ROW else {
        guard result == SQLITE_DONE else { throw error(result) }
        return rows
      }

      rows.append(row(of: statement))
    }
  }

  /// Runs `body` in a transaction: committed when it returns, rolled back
  /// when it throws.
  func transaction<Result>(_ body: () throws -> Result) throws -> Result {
    try executeScript("BEGIN IMMEDIATE")
    do {
      let result = try body()
      try executeScript("COMMIT")
      return result
    } catch {
      try? executeScript("ROLLBACK")
      throw error
    }
  }

  private func prepare(_ sql: String) throws -> OpaquePointer {
    var statement: OpaquePointer?
    let result = sqlite3_prepare_v2(handle, sql, -1, &statement, nil)
    guard result == SQLITE_OK, let statement else { throw error(result) }

    return statement
  }

  private func bind(_ value: SQLiteValue, at index: Int32, in statement: OpaquePointer) throws {
    let result =
      switch value {
      case .null:
        sqlite3_bind_null(statement, index)
      case .integer(let integer):
        sqlite3_bind_int64(statement, index, integer)
      case .real(let real):
        sqlite3_bind_double(statement, index, real)
      case .text(let text):
        sqlite3_bind_text(statement, index, text, -1, Self.transient)
      case .blob(let data):
        data.withUnsafeBytes { bytes in
          sqlite3_bind_blob(statement, index, bytes.baseAddress, Int32(bytes.count), Self.transient)
        }
      }
    try check(result)
  }

  private func row(of statement: OpaquePointer) -> SQLiteRow {
    let count = sqlite3_column_count(statement)
    let values = (0..<count).map { column(at: $0, of: statement) }

    return SQLiteRow(values: values)
  }

  private func column(at index: Int32, of statement: OpaquePointer) -> SQLiteValue {
    switch sqlite3_column_type(statement, index) {
    case SQLITE_INTEGER:
      return .integer(sqlite3_column_int64(statement, index))
    case SQLITE_FLOAT:
      return .real(sqlite3_column_double(statement, index))
    case SQLITE_TEXT:
      guard let text = sqlite3_column_text(statement, index) else { return .text("") }
      return .text(String(cString: text))
    case SQLITE_BLOB:
      let count = Int(sqlite3_column_bytes(statement, index))
      guard let bytes = sqlite3_column_blob(statement, index), count > 0 else {
        return .blob(Data())
      }
      return .blob(Data(bytes: bytes, count: count))
    default:
      return .null
    }
  }

  private func check(_ result: Int32) throws {
    guard result == SQLITE_OK else { throw error(result) }
  }

  private func error(_ result: Int32) -> SQLiteError {
    SQLiteError(code: result, message: String(cString: sqlite3_errmsg(handle)))
  }
}
