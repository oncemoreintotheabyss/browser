import Foundation

/// The JavaScript functions the ported tests build URLs with, for the inputs they give them.
enum JavaScriptEscaping {
  /// `encodeURIComponent`: UTF-8, `%XX` for every byte but letters, digits, and `-_.!~*'()`.
  static func encodeURIComponent(_ text: String) -> String {
    let unreserved = CharacterSet(
      charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_.!~*'()")
    return text.addingPercentEncoding(withAllowedCharacters: unreserved) ?? text
  }

  /// `escape` for scalars up to U+00FF: `%XX` for each but letters, digits, and `@*_+-./`.
  static func escape(_ text: String) -> String {
    let unescaped = Set(
      "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789@*_+-./".unicodeScalars)
    return text.unicodeScalars.map { scalar in
      unescaped.contains(scalar)
        ? String(scalar) : "%" + String(format: "%02X", scalar.value)
    }.joined()
  }
}
