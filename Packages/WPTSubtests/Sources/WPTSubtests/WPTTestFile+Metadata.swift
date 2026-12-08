import Foundation

extension WPTTestFile {
  /// One `// META: key=value` line at the top of a script test.
  struct MetadataEntry: Equatable {
    var key: String
    var value: String
  }

  /// The metadata of a script test: its leading comment lines of the form
  /// `// META: key=value`, in order. Reading stops at the first line that is not a comment.
  ///
  /// https://web-platform-tests.org/writing-tests/testharness.html#auto-generated-test-boilerplate
  func metadata() throws -> [MetadataEntry] {
    var entries: [MetadataEntry] = []
    for line in try text(path).split(separator: "\n", omittingEmptySubsequences: false) {
      let trimmed = line.trimmingCharacters(in: .whitespaces)
      guard trimmed.hasPrefix("//") else { break }
      guard let entry = Self.metadataEntry(trimmed.dropFirst(2)) else { continue }
      entries.append(entry)
    }
    return entries
  }

  private static func metadataEntry(_ comment: Substring) -> MetadataEntry? {
    let text = comment.trimmingCharacters(in: .whitespaces)
    guard text.hasPrefix("META:") else { return nil }
    let pair = text.dropFirst("META:".count).trimmingCharacters(in: .whitespaces)
    guard let equals = pair.firstIndex(of: "=") else { return nil }
    return MetadataEntry(
      key: String(pair[..<equals]),
      value: String(pair[pair.index(after: equals)...])
    )
  }
}
