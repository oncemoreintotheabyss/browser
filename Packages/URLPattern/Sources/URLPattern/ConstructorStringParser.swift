import WebURL

/// Splits a URL pattern written as one string into its components.
/// https://urlpattern.spec.whatwg.org/#constructor-string-parsing
///
/// It works on the lenient tokenizer's tokens, so a group like `:name` or
/// `(regexp)` is never mistaken for a component's delimiter.
struct ConstructorStringParser {
  /// https://urlpattern.spec.whatwg.org/#constructor-string-parser-state
  enum State: Sendable {
    case authority
    case done
    case hash
    case hostname
    case initial
    case password
    case pathname
    case port
    case `protocol`
    case search
    case username
  }

  let input: [Unicode.Scalar]
  let tokens: [PatternToken]
  var result = URLPattern.Init()
  var componentStart = 0
  var tokenIndex = 0
  var tokenIncrement = 1
  var groupDepth = 0
  var hostnameIPv6BracketDepth = 0
  var protocolMatchesASpecialScheme = false
  var state = State.initial

  /// https://urlpattern.spec.whatwg.org/#parse-a-constructor-string
  static func parse(_ input: String) throws(URLPatternError) -> URLPattern.Init {
    var parser = ConstructorStringParser(
      input: Array(input.unicodeScalars),
      tokens: try PatternTokenizer(input, policy: .lenient).tokenize()
    )
    try parser.run()
    // An author who gives a host but no port usually means the default port.
    if parser.result.hostname != nil, parser.result.port == nil {
      parser.result.port = ""
    }
    return parser.result
  }

  private init(input: [Unicode.Scalar], tokens: [PatternToken]) {
    self.input = input
    self.tokens = tokens
  }

  private mutating func run() throws(URLPatternError) {
    while tokenIndex < tokens.count {
      tokenIncrement = 1
      if tokens[tokenIndex].kind == .end {
        guard runAtEnd() else { break }
        tokenIndex += tokenIncrement
        continue
      }
      // Code points inside `{ ... }` never end a component.
      if isGroupOpen {
        groupDepth += 1
        tokenIndex += tokenIncrement
        continue
      }
      if groupDepth > 0 {
        if isGroupClose {
          groupDepth -= 1
        } else {
          tokenIndex += tokenIncrement
          continue
        }
      }
      try runState()
      tokenIndex += tokenIncrement
    }
  }

  /// The steps for the end token. Returns false where the standard breaks
  /// out of the loop.
  private mutating func runAtEnd() -> Bool {
    switch state {
    case .initial:
      // No protocol: a relative pattern, starting at the pathname, search,
      // or hash.
      rewind()
      if isHashPrefix {
        changeState(to: .hash, skip: 1)
      } else if isSearchPrefix {
        changeState(to: .search, skip: 1)
      } else {
        changeState(to: .pathname, skip: 0)
      }
      return true
    case .authority:
      // No `@`: there are no credentials.
      rewindAndSetState(.hostname)
      return true
    default:
      changeState(to: .done, skip: 0)
      return false
    }
  }

  private mutating func runState() throws(URLPatternError) {
    switch state {
    case .initial:
      if isProtocolSuffix {
        rewindAndSetState(.protocol)
      }
    case .protocol: try runProtocolState()
    case .authority: runAuthorityState()
    case .username:
      if isPasswordPrefix {
        changeState(to: .password, skip: 1)
      } else if isIdentityTerminator {
        changeState(to: .hostname, skip: 1)
      }
    case .password:
      if isIdentityTerminator {
        changeState(to: .hostname, skip: 1)
      }
    case .hostname: runHostnameState()
    case .port: changeStateAtPathnameSearchOrHash(pathname: true, search: true)
    case .pathname: changeStateAtPathnameSearchOrHash(pathname: false, search: true)
    case .search: changeStateAtPathnameSearchOrHash(pathname: false, search: false)
    case .hash, .done: break
    }
  }

  private mutating func runProtocolState() throws(URLPatternError) {
    guard isProtocolSuffix else { return }
    try computeProtocolMatchesASpecialScheme()
    if nextIsAuthoritySlashes {
      changeState(to: .authority, skip: 3)
    } else {
      changeState(to: protocolMatchesASpecialScheme ? .authority : .pathname, skip: 1)
    }
  }

  private mutating func runAuthorityState() {
    if isIdentityTerminator {
      rewindAndSetState(.username)
    } else if isPathnameStart || isSearchPrefix || isHashPrefix {
      rewindAndSetState(.hostname)
    }
  }

  private mutating func runHostnameState() {
    if isIPv6Open {
      hostnameIPv6BracketDepth += 1
    } else if isIPv6Close {
      hostnameIPv6BracketDepth -= 1
    } else if isPortPrefix, hostnameIPv6BracketDepth == 0 {
      changeState(to: .port, skip: 1)
    } else {
      changeStateAtPathnameSearchOrHash(pathname: true, search: true)
    }
  }

  /// Moves on to the pathname, search, or hash, whichever starts at the
  /// current token, of those this state can move to.
  private mutating func changeStateAtPathnameSearchOrHash(pathname: Bool, search: Bool) {
    if pathname, isPathnameStart {
      changeState(to: .pathname, skip: 0)
    } else if search, isSearchPrefix {
      changeState(to: .search, skip: 1)
    } else if isHashPrefix {
      changeState(to: .hash, skip: 1)
    }
  }

  /// https://urlpattern.spec.whatwg.org/#compute-protocol-matches-a-special-scheme-flag
  private mutating func computeProtocolMatchesASpecialScheme() throws(URLPatternError) {
    let canonicalizer = URLPatternCanonicalizer()
    let component = try URLPatternComponent(
      makeComponentString(), options: .default,
      encodingCallback: canonicalizer.canonicalizeProtocol)
    if component.matchesASpecialScheme {
      protocolMatchesASpecialScheme = true
    }
  }
}
