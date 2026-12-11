import Foundation

/// One of the standard's index files in `Tests/Fixtures/Spec/`, parsed the way
/// the standard says to: split on LF, drop empty lines and lines starting with
/// "#", split on TAB; the first item is the pointer in decimal, the second the
/// code point in hexadecimal.
///
/// https://encoding.spec.whatwg.org/#indexes
struct SpecIndex {
  struct Entry {
    let pointer: Int
    let codePoint: UInt32
  }

  /// In file order, which is pointer order.
  let entries: [Entry]

  /// - Parameter name: The part of the file name between "index-" and ".txt",
  ///   for example "windows-1252" or "jis0208".
  init(name: String) throws {
    let url = Fixtures.root.appending(path: "Spec/index-\(name).txt")
    let text = try String(contentsOf: url, encoding: .utf8)
    entries = try text.split(separator: "\n").compactMap { line in
      guard !line.hasPrefix("#") else { return nil }
      let items = line.split(separator: "\t")
      guard items.count >= 2,
        let pointer = Int(items[0].trimmingCharacters(in: .whitespaces)),
        items[1].hasPrefix("0x"),
        let codePoint = UInt32(items[1].dropFirst(2), radix: 16)
      else { throw CocoaError(.fileReadCorruptFile) }
      return Entry(pointer: pointer, codePoint: codePoint)
    }
  }

  init(entries: [Entry]) {
    self.entries = entries
  }

  /// Pointer to code point.
  var codePoints: [Int: UInt32] {
    Dictionary(uniqueKeysWithValues: entries.map { ($0.pointer, $0.codePoint) })
  }
}
