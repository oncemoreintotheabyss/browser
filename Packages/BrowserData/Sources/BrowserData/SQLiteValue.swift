import Foundation

/// A value SQLite stores in one column, in one of its storage classes.
enum SQLiteValue: Equatable, Sendable {
  case null
  case integer(Int64)
  case real(Double)
  case text(String)
  case blob(Data)

  init(_ date: Date) {
    self = .real(date.timeIntervalSince1970)
  }

  init(_ url: URL) {
    self = .text(url.absoluteString)
  }

  init(_ integer: Int) {
    self = .integer(Int64(integer))
  }
}
