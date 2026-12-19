import Infra

/// Reads one element of a challenge list, already split at commas outside quoted strings: a
/// parameter (`name = value`, a value being a token or a quoted string) or the start of a
/// challenge (a scheme, then a parameter, a `token68`, or nothing).
///
/// https://www.rfc-editor.org/rfc/rfc9110#section-11.2
struct ChallengeElementReader {
  private let input: [Unicode.Scalar]
  private var position = 0

  init(_ element: String) {
    input = Array(element.unicodeScalars)
  }

  /// The whole element as a parameter, its name lowercased; nil when it is not one.
  mutating func readParameter() -> (name: String, value: String)? {
    let start = position
    guard let name = readToken() else { return nil }
    skipSpace()
    guard position < input.count, input[position] == "=" else {
      position = start
      return nil
    }
    position += 1
    skipSpace()
    guard let value = readValue(), isAtEnd else {
      position = start
      return nil
    }
    return (name.asciiLowercased(), value)
  }

  /// The whole element as the start of a challenge; nil when it is not one.
  mutating func readChallenge() -> AuthenticationChallenge? {
    guard let scheme = readToken() else { return nil }
    skipSpace()
    var challenge = AuthenticationChallenge(scheme: scheme)
    if isAtEnd { return challenge }
    if let parameter = readParameter() {
      challenge.parameters[parameter.name] = parameter.value
      return challenge
    }
    guard let token68 = readToken68() else { return nil }
    challenge.token68 = token68
    return challenge
  }

  private var isAtEnd: Bool { position >= input.count }

  private mutating func skipSpace() {
    while position < input.count, HTTPByte.isTabOrSpace(input[position]) { position += 1 }
  }

  private mutating func readToken() -> String? {
    let start = position
    while position < input.count, HTTPByte.isTokenCodePoint(input[position]) { position += 1 }
    guard position > start else { return nil }
    return HTTPByte.string(input[start..<position])
  }

  /// A token or a quoted string, unescaped.
  private mutating func readValue() -> String? {
    guard position < input.count, input[position] == "\"" else { return readToken() }
    let value = HeaderValueSplitter.collectQuotedString(
      input, at: &position, extractingValue: true)
    return HTTPByte.string(value)
  }

  /// `token68`: letters, digits, `-._~+/`, then any `=`, to the end of the element.
  private mutating func readToken68() -> String? {
    let start = position
    while position < input.count, Self.isToken68CodePoint(input[position]) { position += 1 }
    let body = position
    while position < input.count, input[position] == "=" { position += 1 }
    guard position > start, body > start, isAtEnd else { return nil }
    return HTTPByte.string(input[start..<position])
  }

  private static func isToken68CodePoint(_ scalar: Unicode.Scalar) -> Bool {
    switch scalar {
    case "0"..."9", "A"..."Z", "a"..."z", "-", ".", "_", "~", "+", "/": true
    default: false
    }
  }
}
