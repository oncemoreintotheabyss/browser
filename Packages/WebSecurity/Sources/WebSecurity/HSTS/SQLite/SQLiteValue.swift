import Foundation

/// A value SQLite stores in one column, in one of the storage classes this
/// package uses.
enum SQLiteValue: Equatable {
  case null
  case integer(Int64)
  case real(Double)
  case text(String)

  init(_ date: Date) {
    self = .real(date.timeIntervalSince1970)
  }

  init(_ flag: Bool) {
    self = .integer(flag ? 1 : 0)
  }
}
