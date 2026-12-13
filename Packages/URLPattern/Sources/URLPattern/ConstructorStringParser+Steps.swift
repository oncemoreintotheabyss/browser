import WebURL

extension ConstructorStringParser {
  /// https://urlpattern.spec.whatwg.org/#change-state
  mutating func changeState(to newState: State, skip: Int) {
    if state != .initial, state != .authority, state != .done {
      setResult(for: state, to: makeComponentString())
    }
    if state != .initial, newState != .done {
      fillInSkippedComponents(before: newState)
    }
    state = newState
    tokenIndex += skip
    componentStart = tokenIndex
    tokenIncrement = 0
  }

  /// Gives the components between the current state and `newState` that
  /// the string leaves out their implied values.
  private mutating func fillInSkippedComponents(before newState: State) {
    let isBeforeHostname = [.protocol, .authority, .username, .password].contains(state)
    let isBeforePathname = isBeforeHostname || state == .hostname || state == .port
    let isBeforeSearch = isBeforePathname || state == .pathname
    if isBeforeHostname, [.port, .pathname, .search, .hash].contains(newState),
      result.hostname == nil
    {
      result.hostname = ""
    }
    if isBeforePathname, newState == .search || newState == .hash, result.pathname == nil {
      result.pathname = protocolMatchesASpecialScheme ? "/" : ""
    }
    if isBeforeSearch, newState == .hash, result.search == nil {
      result.search = ""
    }
  }

  private mutating func setResult(for state: State, to value: String) {
    switch state {
    case .hash: result.hash = value
    case .hostname: result.hostname = value
    case .password: result.password = value
    case .pathname: result.pathname = value
    case .port: result.port = value
    case .protocol: result.protocol = value
    case .search: result.search = value
    case .username: result.username = value
    case .authority, .done, .initial: break
    }
  }

  /// https://urlpattern.spec.whatwg.org/#rewind
  mutating func rewind() {
    tokenIndex = componentStart
    tokenIncrement = 0
  }

  /// https://urlpattern.spec.whatwg.org/#rewind-and-set-state
  mutating func rewindAndSetState(_ newState: State) {
    rewind()
    state = newState
  }

  /// https://urlpattern.spec.whatwg.org/#get-a-safe-token
  private func safeToken(at index: Int) -> PatternToken {
    index < tokens.count ? tokens[index] : tokens[tokens.count - 1]
  }

  /// https://urlpattern.spec.whatwg.org/#is-a-non-special-pattern-char
  private func isNonSpecialPatternChar(at index: Int, _ value: String) -> Bool {
    let token = safeToken(at: index)
    guard token.value == value else { return false }
    return token.kind == .char || token.kind == .escapedChar || token.kind == .invalidChar
  }

  /// https://urlpattern.spec.whatwg.org/#is-a-protocol-suffix
  var isProtocolSuffix: Bool { isNonSpecialPatternChar(at: tokenIndex, ":") }

  /// https://urlpattern.spec.whatwg.org/#next-is-authority-slashes
  var nextIsAuthoritySlashes: Bool {
    isNonSpecialPatternChar(at: tokenIndex + 1, "/")
      && isNonSpecialPatternChar(at: tokenIndex + 2, "/")
  }

  /// https://urlpattern.spec.whatwg.org/#is-an-identity-terminator
  var isIdentityTerminator: Bool { isNonSpecialPatternChar(at: tokenIndex, "@") }

  /// https://urlpattern.spec.whatwg.org/#is-a-password-prefix
  var isPasswordPrefix: Bool { isNonSpecialPatternChar(at: tokenIndex, ":") }

  /// https://urlpattern.spec.whatwg.org/#is-a-port-prefix
  var isPortPrefix: Bool { isNonSpecialPatternChar(at: tokenIndex, ":") }

  /// https://urlpattern.spec.whatwg.org/#is-a-pathname-start
  var isPathnameStart: Bool { isNonSpecialPatternChar(at: tokenIndex, "/") }

  /// https://urlpattern.spec.whatwg.org/#is-a-search-prefix
  var isSearchPrefix: Bool {
    if isNonSpecialPatternChar(at: tokenIndex, "?") {
      return true
    }
    guard tokens[tokenIndex].value == "?" else { return false }
    guard tokenIndex > 0 else { return true }
    // A `?` after a group is the group's modifier.
    switch safeToken(at: tokenIndex - 1).kind {
    case .asterisk, .close, .name, .regexp: return false
    default: return true
    }
  }

  /// https://urlpattern.spec.whatwg.org/#is-a-hash-prefix
  var isHashPrefix: Bool { isNonSpecialPatternChar(at: tokenIndex, "#") }

  /// https://urlpattern.spec.whatwg.org/#is-a-group-open
  var isGroupOpen: Bool { tokens[tokenIndex].kind == .open }

  /// https://urlpattern.spec.whatwg.org/#is-a-group-close
  var isGroupClose: Bool { tokens[tokenIndex].kind == .close }

  /// https://urlpattern.spec.whatwg.org/#is-an-ipv6-open
  var isIPv6Open: Bool { isNonSpecialPatternChar(at: tokenIndex, "[") }

  /// https://urlpattern.spec.whatwg.org/#is-an-ipv6-close
  var isIPv6Close: Bool { isNonSpecialPatternChar(at: tokenIndex, "]") }

  /// https://urlpattern.spec.whatwg.org/#make-a-component-string
  func makeComponentString() -> String {
    let startIndex = safeToken(at: componentStart).index
    let endIndex = tokens[tokenIndex].index
    return String(String.UnicodeScalarView(input[startIndex..<endIndex]))
  }
}
