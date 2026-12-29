import Foundation

/// The line this package's `testdriver-vendor.js` writes to the console for each command the
/// page sends, and the command it carries.
struct TestDriverCommand: Decodable {
  /// What the line starts with, which no page writes by accident.
  static let marker = "\u{1}testdriver "

  /// The number the page settles the command's promise by.
  let id: Int

  /// The command's name in `test_driver_internal`, such as `get_named_cookie`.
  let command: String

  /// The cookie `get_named_cookie` asks for.
  let name: String?

  /// The command on a console line, or nil when the line is not one.
  init?(line: String) {
    guard line.hasPrefix(Self.marker) else { return nil }
    let json = Data(line.dropFirst(Self.marker.count).utf8)
    guard let decoded = try? JSONDecoder().decode(Self.self, from: json) else { return nil }
    self = decoded
  }
}
