import Foundation

/// One alternative service an `Alt-Svc` field value offers (RFC 7838 section 3): a protocol,
/// where to reach it, and for how long.
///
/// https://www.rfc-editor.org/rfc/rfc7838#section-3
struct AltService: Hashable, Sendable {
  var protocolID: String
  /// The alternative host, or nil for the origin's own.
  var host: String?
  var port: UInt16
  /// Seconds the alternative may be used for (`ma`, 24 hours by default).
  var maxAge: Int

  /// The alternatives a field value offers, in order; nil for `clear`, which withdraws them
  /// all. Alternatives that do not parse are skipped.
  static func parse(_ value: String) -> [AltService]? {
    let trimmed = value.trimmingCharacters(in: .whitespaces)
    if trimmed == "clear" { return nil }
    return split(trimmed, on: ",").compactMap(alternative)
  }

  private static func alternative(_ text: String) -> AltService? {
    let parts = split(text, on: ";")
    guard let first = parts.first, let equals = first.firstIndex(of: "=") else { return nil }
    let protocolID =
      (first[..<equals].trimmingCharacters(in: .whitespaces).removingPercentEncoding) ?? ""
    let authority = unquoted(
      first[first.index(after: equals)...].trimmingCharacters(in: .whitespaces))
    guard let colon = authority.lastIndex(of: ":"),
      let port = UInt16(authority[authority.index(after: colon)...])
    else { return nil }
    let host = String(authority[..<colon])
    var maxAge = 86_400
    for parameter in parts.dropFirst() {
      let pair = parameter.split(separator: "=", maxSplits: 1).map {
        $0.trimmingCharacters(in: .whitespaces)
      }
      if pair.count == 2, pair[0].lowercased() == "ma", let seconds = Int(unquoted(pair[1])) {
        maxAge = seconds
      }
    }
    return AltService(
      protocolID: protocolID, host: host.isEmpty ? nil : host, port: port, maxAge: maxAge)
  }

  /// Splits on `separator` outside quoted strings.
  private static func split(_ text: String, on separator: Character) -> [String] {
    var parts: [String] = []
    var current = ""
    var isQuoted = false
    for character in text {
      if character == "\"" { isQuoted.toggle() }
      if character == separator, !isQuoted {
        parts.append(current)
        current = ""
      } else {
        current.append(character)
      }
    }
    parts.append(current)
    return parts.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
  }

  private static func unquoted(_ text: String) -> String {
    guard text.count >= 2, text.hasPrefix("\""), text.hasSuffix("\"") else { return text }
    return String(text.dropFirst().dropLast())
  }
}
