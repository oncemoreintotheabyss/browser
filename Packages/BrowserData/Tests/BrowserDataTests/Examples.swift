import Foundation

/// Fixed URLs and times for the store tests.
enum Examples {
  static let swift = URL(string: "https://www.swift.org/documentation/")!
  static let github = URL(string: "https://github.com/swiftlang/swift")!
  static let example = URL(string: "https://example.com/")!
  static let wikipedia = URL(string: "https://en.wikipedia.org/wiki/Web_browser")!

  /// A time a whole number of seconds after another, so equality is exact.
  static func time(_ seconds: Int) -> Date {
    Date(timeIntervalSince1970: 1_800_000_000 + TimeInterval(seconds))
  }
}
