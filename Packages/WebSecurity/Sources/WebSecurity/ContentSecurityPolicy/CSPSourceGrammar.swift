/// The productions of the source list grammar that are more than a keyword.
///
/// https://w3c.github.io/webappsec-csp/#framework-directive-source-list
enum CSPSourceGrammar {
  /// `scheme` from RFC 3986 section 3.1: a letter, then letters, digits, `+`, `-`, and `.`.
  static func isScheme(_ text: some StringProtocol) -> Bool {
    guard let first = text.unicodeScalars.first, ASCII.isAlpha(first) else { return false }

    return text.unicodeScalars.dropFirst().allSatisfy { scalar in
      ASCII.isAlpha(scalar) || ASCII.isDigit(scalar) || "+-.".unicodeScalars.contains(scalar)
    }
  }

  /// `base64-value`: base64 or base64url characters, then at most two `=`.
  static func isBase64Value(_ text: String) -> Bool {
    let body = text.unicodeScalars.reversed().drop { $0 == "=" }
    guard !body.isEmpty, text.unicodeScalars.count - body.count <= 2 else { return false }

    return body.allSatisfy { scalar in
      ASCII.isAlpha(scalar) || ASCII.isDigit(scalar) || "+/-_".unicodeScalars.contains(scalar)
    }
  }

  /// Parses `[ scheme-part "://" ] host-part [ ":" port-part ] [ path-part ]`.
  static func hostSource(_ token: String) -> CSPHostSource? {
    var rest = Substring(token)
    var scheme: String?
    if let separator = rest.range(of: "://"), isScheme(rest[..<separator.lowerBound]) {
      scheme = String(rest[..<separator.lowerBound])
      rest = rest[separator.upperBound...]
    }
    let hostEnd = rest.firstIndex { $0 == ":" || $0 == "/" } ?? rest.endIndex
    let host = String(rest[..<hostEnd])
    guard isHostPart(host) else { return nil }

    rest = rest[hostEnd...]
    var port: String?
    if rest.first == ":" {
      let portEnd = rest.firstIndex(of: "/") ?? rest.endIndex
      let digits = rest[rest.index(after: rest.startIndex)..<portEnd]
      guard isPortPart(digits) else { return nil }

      port = String(digits)
      rest = rest[portEnd...]
    }
    guard rest.isEmpty || isPathPart(rest) else { return nil }

    return CSPHostSource(scheme: scheme, host: host, port: port, path: String(rest))
  }

  /// `"*" / [ "*." ] 1*host-char *( "." 1*host-char ) [ "." ]`.
  static func isHostPart(_ host: String) -> Bool {
    if host == "*" { return true }
    var labels = host.split(separator: ".", omittingEmptySubsequences: false)
    if labels.first == "*" { labels.removeFirst() }
    if labels.count > 1, labels.last == "" { labels.removeLast() }
    return !labels.isEmpty
      && labels.allSatisfy { label in
        !label.isEmpty
          && label.unicodeScalars.allSatisfy { ASCII.isAlpha($0) || ASCII.isDigit($0) || $0 == "-" }
      }
  }

  /// `1*DIGIT / "*"`.
  static func isPortPart(_ port: Substring) -> Bool {
    port == "*" || (!port.isEmpty && port.unicodeScalars.allSatisfy(ASCII.isDigit))
  }

  /// RFC 3986's `path-absolute`, without `;` or `,`: `/`, then segments of `pchar`, the first
  /// not empty.
  static func isPathPart(_ path: Substring) -> Bool {
    guard path.first == "/", !path.hasPrefix("//") else { return false }

    let scalars = Array(path.unicodeScalars)
    var index = 0
    while index < scalars.count {
      let scalar = scalars[index]
      if scalar == "%" {
        guard index + 2 < scalars.count, ASCII.isHexDigit(scalars[index + 1]),
          ASCII.isHexDigit(scalars[index + 2])
        else { return false }

        index += 3
        continue
      }
      guard isPathCharacter(scalar) else { return false }

      index += 1
    }
    return true
  }

  /// `pchar` and `/`, less `;` and `,`, and less `%`, which starts a percent-encoded byte.
  private static func isPathCharacter(_ scalar: Unicode.Scalar) -> Bool {
    ASCII.isAlpha(scalar) || ASCII.isDigit(scalar)
      || "-._~!$&'()*+=:@/".unicodeScalars.contains(scalar)
  }
}
