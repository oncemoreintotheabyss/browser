import Foundation

/// The single-byte indexes web-platform-tests ships inside
/// `encoding/resources/single-byte-decoder.js`, as a JavaScript object literal
/// with one line per encoding:
///
///     "IBM866":[1040,1041,...],
///
/// A `null` in an array is a pointer the index does not have.
struct WPTSingleByteIndexes {
  /// Encoding name to its 128 code points.
  let indexes: [String: [UInt32?]]

  init() throws {
    let url = Fixtures.wptEncoding.appending(path: "resources/single-byte-decoder.js")
    let script = try String(contentsOf: url, encoding: .utf8)
    var indexes: [String: [UInt32?]] = [:]
    for line in script.split(separator: "\n") {
      let trimmed = line.trimmingCharacters(in: .whitespaces)
      guard trimmed.hasPrefix("\""),
        let separator = trimmed.range(of: "\":["),
        let end = trimmed.lastIndex(of: "]")
      else { continue }
      let name = String(trimmed[trimmed.index(after: trimmed.startIndex)..<separator.lowerBound])
      let array = trimmed[trimmed.index(before: separator.upperBound)...end]
      indexes[name] = try JSONDecoder().decode([UInt32?].self, from: Data(array.utf8))
    }
    self.indexes = indexes
  }
}
