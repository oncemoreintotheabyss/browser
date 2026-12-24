import Foundation

/// Python's `parse_qs` over ISO-8859-1, as `cookie_helper.py` reads its query and form body:
/// `&`-separated pairs, `+` for a space, and `%XX` for a byte, blank values kept.
/// `FormEncoding`'s parser decodes as UTF-8, and the server's bytes must come through as bytes.
struct FormParameters {
  private var pairs: [(name: [UInt8], value: [UInt8])] = []

  init(_ bytes: [UInt8]) {
    for pair in bytes.split(separator: UInt8(ascii: "&")) where !pair.isEmpty {
      let parts = pair.split(
        separator: UInt8(ascii: "="), maxSplits: 1, omittingEmptySubsequences: false)
      guard parts.count == 2 else { continue }
      pairs.append((Self.unquoted(parts[0]), Self.unquoted(parts[1])))
    }
  }

  func all(_ name: String) -> [[UInt8]] {
    pairs.filter { $0.name == Array(name.utf8) }.map(\.value)
  }

  func last(_ name: String) -> [UInt8]? {
    all(name).last
  }

  /// Python's `quote` with no safe characters: every byte but letters, digits, and `_.-~`
  /// percent-encoded.
  static func quoted(_ bytes: [UInt8]) -> [UInt8] {
    let unreserved = Set(
      Array("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789_.-~".utf8))
    return bytes.flatMap { byte -> [UInt8] in
      guard !unreserved.contains(byte) else { return [byte] }
      return Array(String(format: "%%%02X", byte).utf8)
    }
  }

  private static func unquoted(_ bytes: ArraySlice<UInt8>) -> [UInt8] {
    var output: [UInt8] = []
    var index = bytes.startIndex
    while index < bytes.endIndex {
      let byte = bytes[index]
      if byte == UInt8(ascii: "+") {
        output.append(UInt8(ascii: " "))
      } else if byte == UInt8(ascii: "%"), index + 2 < bytes.endIndex,
        let decoded = UInt8(
          String(decoding: bytes[(index + 1)...(index + 2)], as: UTF8.self), radix: 16)
      {
        output.append(decoded)
        index += 2
      } else {
        output.append(byte)
      }
      index += 1
    }
    return output
  }
}
