import Foundation

/// One row a query returned, read by column index.
struct SQLiteRow {
  let values: [SQLiteValue]

  func integer(at index: Int) -> Int64 {
    guard case .integer(let value) = values[index] else { return 0 }

    return value
  }

  func real(at index: Int) -> Double? {
    switch values[index] {
    case .real(let value): value
    case .integer(let value): Double(value)
    default: nil
    }
  }

  func text(at index: Int) -> String {
    guard case .text(let value) = values[index] else { return "" }

    return value
  }

  func flag(at index: Int) -> Bool {
    integer(at: index) != 0
  }

  func date(at index: Int) -> Date {
    Date(timeIntervalSince1970: real(at: index) ?? 0)
  }
}
