import Foundation

/// One row a query returned, read by column index.
struct SQLiteRow: Sendable {
  let values: [SQLiteValue]

  func integer(at index: Int) -> Int64 {
    guard case .integer(let value) = values[index] else { return 0 }

    return value
  }

  func real(at index: Int) -> Double {
    switch values[index] {
    case .real(let value): value
    case .integer(let value): Double(value)
    default: 0
    }
  }

  func text(at index: Int) -> String {
    guard case .text(let value) = values[index] else { return "" }

    return value
  }

  func optionalText(at index: Int) -> String? {
    guard case .text(let value) = values[index] else { return nil }

    return value
  }

  func blob(at index: Int) -> Data {
    switch values[index] {
    case .blob(let value): value
    case .text(let value): Data(value.utf8)
    default: Data()
    }
  }

  func date(at index: Int) -> Date {
    Date(timeIntervalSince1970: real(at: index))
  }

  func url(at index: Int) -> URL? {
    optionalText(at: index).flatMap(URL.init(string:))
  }
}
