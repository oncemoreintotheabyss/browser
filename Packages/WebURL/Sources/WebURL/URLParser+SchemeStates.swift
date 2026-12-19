import Infra

extension URLParser {
  /// https://url.spec.whatwg.org/#scheme-start-state
  mutating func runSchemeStartState(_ scalar: Unicode.Scalar?) -> Step {
    if let scalar, scalar.isASCIIAlpha {
      buffer.unicodeScalars.append(scalar.asciiLowercased)
      state = .scheme
    } else if stateOverride == nil {
      state = .noScheme
      pointer -= 1
    } else {
      return .failure
    }
    return .proceed
  }

  /// https://url.spec.whatwg.org/#scheme-state
  mutating func runSchemeState(_ scalar: Unicode.Scalar?) -> Step {
    if let scalar, isSchemeCodePoint(scalar) {
      buffer.unicodeScalars.append(scalar.asciiLowercased)
      return .proceed
    }
    if scalar == ":" {
      return finishScheme()
    }
    guard stateOverride == nil else { return .failure }
    buffer = ""
    state = .noScheme
    // Start over from the first code point.
    pointer = -1
    return .proceed
  }

  private func isSchemeCodePoint(_ scalar: Unicode.Scalar) -> Bool {
    scalar.isASCIIAlphanumeric || scalar == "+" || scalar == "-" || scalar == "."
  }

  /// The scheme state's steps for the `:` that ends a scheme.
  private mutating func finishScheme() -> Step {
    if stateOverride != nil {
      guard canChangeScheme(to: buffer) else { return .finished }
      url.scheme = buffer
      if url.port == SpecialScheme(url.scheme)?.defaultPort {
        url.port = nil
      }
      return .finished
    }

    url.scheme = buffer
    buffer = ""
    if url.scheme == "file" {
      state = .file
    } else if url.isSpecial, let base, base.scheme == url.scheme {
      state = .specialRelativeOrAuthority
    } else if url.isSpecial {
      state = .specialAuthoritySlashes
    } else if remaining.first == "/" {
      state = .pathOrAuthority
      pointer += 1
    } else {
      url.path = .opaque("")
      state = .opaquePath
    }
    return .proceed
  }

  /// Whether the protocol setter may replace the scheme with `newScheme`:
  /// not across the special/non-special line, and not to or from `file`
  /// when that would leave an impossible URL.
  private func canChangeScheme(to newScheme: String) -> Bool {
    let isNewSchemeSpecial = SpecialScheme(newScheme) != nil
    if url.isSpecial != isNewSchemeSpecial {
      return false
    }
    if url.includesCredentials || url.port != nil, newScheme == "file" {
      return false
    }
    if url.scheme == "file", url.host == .empty {
      return false
    }
    return true
  }

  /// https://url.spec.whatwg.org/#no-scheme-state
  mutating func runNoSchemeState(_ scalar: Unicode.Scalar?) -> Step {
    guard let base else { return .failure }
    if base.hasOpaquePath {
      guard scalar == "#" else { return .failure }
      url.scheme = base.scheme
      url.path = base.path
      url.query = base.query
      url.fragment = ""
      state = .fragment
    } else if base.scheme != "file" {
      state = .relative
      pointer -= 1
    } else {
      state = .file
      pointer -= 1
    }
    return .proceed
  }

  /// https://url.spec.whatwg.org/#special-relative-or-authority-state
  mutating func runSpecialRelativeOrAuthorityState(_ scalar: Unicode.Scalar?) -> Step {
    if scalar == "/", remaining.first == "/" {
      state = .specialAuthorityIgnoreSlashes
      pointer += 1
    } else {
      state = .relative
      pointer -= 1
    }
    return .proceed
  }

  /// https://url.spec.whatwg.org/#path-or-authority-state
  mutating func runPathOrAuthorityState(_ scalar: Unicode.Scalar?) -> Step {
    if scalar == "/" {
      state = .authority
    } else {
      state = .path
      pointer -= 1
    }
    return .proceed
  }

  /// https://url.spec.whatwg.org/#relative-state
  mutating func runRelativeState(_ scalar: Unicode.Scalar?) -> Step {
    guard let base else { return .failure }
    url.scheme = base.scheme
    if scalar == "/" || isSpecialBackslash(scalar) {
      state = .relativeSlash
      return .proceed
    }

    url.username = base.username
    url.password = base.password
    url.host = base.host
    url.port = base.port
    url.path = base.path
    url.query = base.query
    if scalar == "?" {
      url.query = ""
      state = .query
    } else if scalar == "#" {
      url.fragment = ""
      state = .fragment
    } else if scalar != nil {
      url.query = nil
      url.shortenPath()
      state = .path
      pointer -= 1
    }
    return .proceed
  }

  /// https://url.spec.whatwg.org/#relative-slash-state
  mutating func runRelativeSlashState(_ scalar: Unicode.Scalar?) -> Step {
    if url.isSpecial, scalar == "/" || scalar == "\\" {
      state = .specialAuthorityIgnoreSlashes
    } else if scalar == "/" {
      state = .authority
    } else {
      url.username = base?.username ?? ""
      url.password = base?.password ?? ""
      url.host = base?.host
      url.port = base?.port
      state = .path
      pointer -= 1
    }
    return .proceed
  }
}
