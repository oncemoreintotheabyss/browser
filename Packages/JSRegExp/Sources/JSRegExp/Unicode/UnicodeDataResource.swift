import Foundation

/// The Unicode data files in `Resources/`, which `script/generate-unicode-data` writes from the
/// Unicode Character Database for what the system's ICU does not expose.
enum UnicodeDataResource {
  /// The data lines of a resource, each split at spaces. Comment lines start with `#`.
  static func records(named name: String) -> [[Substring]] {
    guard let url = Bundle.module.url(forResource: name, withExtension: "txt"),
      let text = try? String(contentsOf: url, encoding: .utf8)
    else {
      preconditionFailure("JSRegExp's resource \(name).txt is missing from its bundle.")
    }
    return text.split(separator: "\n").compactMap { line in
      line.hasPrefix("#") ? nil : line.split(separator: " ")
    }
  }
}
