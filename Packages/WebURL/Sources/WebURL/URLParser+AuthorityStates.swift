import Infra

extension URLParser {
  /// https://url.spec.whatwg.org/#special-authority-slashes-state
  mutating func runSpecialAuthoritySlashesState(_ scalar: Unicode.Scalar?) -> Step {
    state = .specialAuthorityIgnoreSlashes
    if scalar == "/", remaining.first == "/" {
      pointer += 1
    } else {
      pointer -= 1
    }
    return .proceed
  }

  /// https://url.spec.whatwg.org/#special-authority-ignore-slashes-state
  mutating func runSpecialAuthorityIgnoreSlashesState(_ scalar: Unicode.Scalar?) -> Step {
    if scalar != "/", scalar != "\\" {
      state = .authority
      pointer -= 1
    }
    return .proceed
  }

  /// https://url.spec.whatwg.org/#authority-state
  mutating func runAuthorityState(_ scalar: Unicode.Scalar?) -> Step {
    if scalar == "@" {
      takeCredentialsFromBuffer()
    } else if isEndOfComponent(scalar) || isSpecialBackslash(scalar) {
      if atSignSeen, buffer.isEmpty {
        return .failure
      }
      // Go back to the start of the host and parse it in the host state.
      pointer -= buffer.unicodeScalars.count + 1
      buffer = ""
      state = .host
    } else if let scalar {
      buffer.unicodeScalars.append(scalar)
    }
    return .proceed
  }

  /// The authority state's steps for `@`: what the buffer holds so far is
  /// the username and, after the first `:`, the password.
  private mutating func takeCredentialsFromBuffer() {
    if atSignSeen {
      buffer = "%40" + buffer
    }
    atSignSeen = true
    for codePoint in buffer.unicodeScalars {
      if codePoint == ":", !passwordTokenSeen {
        passwordTokenSeen = true
        continue
      }
      let encodedCodePoints = PercentEncodeSet.userinfo.percentEncode(codePoint)
      if passwordTokenSeen {
        url.password += encodedCodePoints
      } else {
        url.username += encodedCodePoints
      }
    }
    buffer = ""
  }

  /// https://url.spec.whatwg.org/#host-state, which is also the hostname state.
  mutating func runHostState(_ scalar: Unicode.Scalar?) -> Step {
    if stateOverride != nil, url.scheme == "file" {
      pointer -= 1
      state = .fileHost
      return .proceed
    }
    if scalar == ":", !insideBrackets {
      if buffer.isEmpty || stateOverride == .hostname {
        return .failure
      }
      guard let host = HostParser().parse(buffer, isOpaque: !url.isSpecial) else { return .failure }
      url.host = host
      buffer = ""
      state = .port
      return .proceed
    }
    if isEndOfComponent(scalar) || isSpecialBackslash(scalar) {
      pointer -= 1
      return finishHost()
    }
    if scalar == "[" {
      insideBrackets = true
    } else if scalar == "]" {
      insideBrackets = false
    }
    if let scalar {
      buffer.unicodeScalars.append(scalar)
    }
    return .proceed
  }

  /// The host state's steps for the code point that ends a host without a
  /// port.
  private mutating func finishHost() -> Step {
    if url.isSpecial, buffer.isEmpty {
      return .failure
    }
    if stateOverride != nil, buffer.isEmpty, url.includesCredentials || url.port != nil {
      return .failure
    }
    guard let host = HostParser().parse(buffer, isOpaque: !url.isSpecial) else { return .failure }
    url.host = host
    buffer = ""
    state = .pathStart
    return stateOverride == nil ? .proceed : .finished
  }

  /// https://url.spec.whatwg.org/#port-state
  mutating func runPortState(_ scalar: Unicode.Scalar?) -> Step {
    if let scalar, scalar.isASCIIDigit {
      buffer.unicodeScalars.append(scalar)
      return .proceed
    }
    guard isEndOfComponent(scalar) || isSpecialBackslash(scalar) || stateOverride != nil else {
      return .failure
    }
    if !buffer.isEmpty {
      // More digits than a 16-bit unsigned integer holds is a failure too.
      guard let port = UInt16(buffer) else { return .failure }
      url.port = port == SpecialScheme(url.scheme)?.defaultPort ? nil : port
      buffer = ""
      if stateOverride != nil {
        return .finished
      }
    }
    if stateOverride != nil {
      return .failure
    }
    state = .pathStart
    pointer -= 1
    return .proceed
  }
}
