import Fetch

/// The directives of a message's `Cache-Control` header fields (RFC 9111 section 5.2), names
/// lowercased, each with its argument if it has one. A directive given twice keeps its first
/// occurrence, and `duplicated` says so: RFC 9111 section 4.2.1 treats a response with an
/// invalid or duplicated freshness directive as stale.
///
/// https://www.rfc-editor.org/rfc/rfc9111#section-5.2
struct CacheControl: Sendable {
  private var directives: [String: String?] = [:]
  private(set) var duplicated: Set<String> = []

  init(_ headerList: HeaderList) {
    for header in headerList where header.name.lowercased() == "cache-control" {
      for item in Self.items(header.value) {
        let parts = item.split(separator: "=", maxSplits: 1).map(String.init)
        let name = parts[0].trimmingCharacters(in: .whitespaces).lowercased()
        guard !name.isEmpty else { continue }
        let argument = parts.count > 1 ? Self.unquoted(parts[1]) : nil
        if directives.keys.contains(name) {
          duplicated.insert(name)
        } else {
          directives[name] = .some(argument)
        }
      }
    }
  }

  func contains(_ name: String) -> Bool { directives.keys.contains(name) }

  /// The argument of `name`, if it has one.
  func argument(_ name: String) -> String? { directives[name] ?? nil }

  /// The delta-seconds argument of `name` (section 1.2.2): digits, or `nil` when absent or
  /// invalid. A value too large to hold is the largest one.
  func seconds(_ name: String) -> Int? {
    guard let argument = argument(name), !argument.isEmpty,
      argument.utf8.allSatisfy({ (48...57).contains($0) })
    else { return nil }
    return Int(argument) ?? Int(Int32.max)
  }

  /// Splits a header value at commas outside quoted strings.
  private static func items(_ value: String) -> [String] {
    var items: [String] = []
    var current = ""
    var isQuoted = false
    var isEscaped = false
    for character in value {
      if isEscaped {
        isEscaped = false
      } else if isQuoted, character == "\\" {
        isEscaped = true
      } else if character == "\"" {
        isQuoted.toggle()
      } else if character == ",", !isQuoted {
        items.append(current.trimmingCharacters(in: .whitespaces))
        current = ""
        continue
      }
      current.append(character)
    }
    items.append(current.trimmingCharacters(in: .whitespaces))
    return items.filter { !$0.isEmpty }
  }

  private static func unquoted(_ text: String) -> String {
    let trimmed = text.trimmingCharacters(in: .whitespaces)
    guard trimmed.count >= 2, trimmed.hasPrefix("\""), trimmed.hasSuffix("\"") else {
      return trimmed
    }
    var result = ""
    var isEscaped = false
    for character in trimmed.dropFirst().dropLast() {
      if !isEscaped, character == "\\" {
        isEscaped = true
        continue
      }
      isEscaped = false
      result.append(character)
    }
    return result
  }
}
