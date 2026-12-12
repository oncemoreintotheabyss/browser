extension URLParser {
  /// https://url.spec.whatwg.org/#path-start-state
  mutating func runPathStartState(_ scalar: Unicode.Scalar?) -> Step {
    if url.isSpecial {
      state = .path
      if scalar != "/", scalar != "\\" {
        pointer -= 1
      }
    } else if stateOverride == nil, scalar == "?" {
      url.query = ""
      state = .query
    } else if stateOverride == nil, scalar == "#" {
      url.fragment = ""
      state = .fragment
    } else if scalar != nil {
      state = .path
      if scalar != "/" {
        pointer -= 1
      }
    } else if stateOverride != nil, url.host == nil {
      url.pathSegments.append("")
    }
    return .proceed
  }

  /// https://url.spec.whatwg.org/#path-state
  mutating func runPathState(_ scalar: Unicode.Scalar?) -> Step {
    let isSeparator = scalar == "/" || isSpecialBackslash(scalar)
    let startsQueryOrFragment = stateOverride == nil && (scalar == "?" || scalar == "#")
    guard let scalar, !isSeparator, !startsQueryOrFragment else {
      appendBufferToPath(isFollowedBySeparator: isSeparator)
      buffer = ""
      if scalar == "?" {
        url.query = ""
        state = .query
      } else if scalar == "#" {
        url.fragment = ""
        state = .fragment
      }
      return .proceed
    }
    buffer += PercentEncodeSet.path.percentEncode(scalar)
    return .proceed
  }

  /// The path state's steps for the end of a segment: dot segments are
  /// resolved, anything else is appended to the path.
  private mutating func appendBufferToPath(isFollowedBySeparator: Bool) {
    let segment = PathSegment(buffer)
    if segment.isDoubleDot {
      url.shortenPath()
      if !isFollowedBySeparator {
        url.pathSegments.append("")
      }
    } else if segment.isSingleDot {
      if !isFollowedBySeparator {
        url.pathSegments.append("")
      }
    } else {
      if url.scheme == "file", url.pathSegments.isEmpty, WindowsDriveLetter().matches(buffer) {
        // Normalize the drive letter: `C|` becomes `C:`.
        buffer = String(buffer.unicodeScalars.prefix(1)) + ":"
      }
      url.pathSegments.append(buffer)
    }
  }

  /// https://url.spec.whatwg.org/#cannot-be-a-base-url-path-state
  mutating func runOpaquePathState(_ scalar: Unicode.Scalar?) -> Step {
    guard case .opaque(var path) = url.path else { return .failure }
    if scalar == "?" {
      url.query = ""
      state = .query
    } else if scalar == "#" {
      url.fragment = ""
      state = .fragment
    } else if scalar == " " {
      // A space right before the query or fragment would be lost when the
      // serialization is parsed again, so it is percent-encoded.
      let next = remaining.first
      path += next == "?" || next == "#" ? "%20" : " "
    } else if let scalar {
      path += PercentEncodeSet.c0Control.percentEncode(scalar)
    }
    url.path = .opaque(path)
    return .proceed
  }

  /// https://url.spec.whatwg.org/#query-state
  mutating func runQueryState(_ scalar: Unicode.Scalar?) -> Step {
    let startsFragment = stateOverride == nil && scalar == "#"
    guard let scalar, !startsFragment else {
      // A non-special or WebSocket URL's query is always UTF-8.
      let isWebSocket = url.scheme == "ws" || url.scheme == "wss"
      let encoding = url.isSpecial && !isWebSocket ? queryEncoding : nil
      let queryPercentEncodeSet: PercentEncodeSet = url.isSpecial ? .specialQuery : .query
      let encoded = queryPercentEncodeSet.percentEncode(buffer, encoding: encoding)
      url.query = (url.query ?? "") + encoded
      buffer = ""
      if scalar == "#" {
        url.fragment = ""
        state = .fragment
      }
      return .proceed
    }
    buffer.unicodeScalars.append(scalar)
    return .proceed
  }

  /// https://url.spec.whatwg.org/#fragment-state
  mutating func runFragmentState(_ scalar: Unicode.Scalar?) -> Step {
    if let scalar {
      url.fragment = (url.fragment ?? "") + PercentEncodeSet.fragment.percentEncode(scalar)
    }
    return .proceed
  }
}

/// A URL path segment, for the dot-segment checks.
/// https://url.spec.whatwg.org/#single-dot-path-segment
struct PathSegment: Sendable {
  private let lowercased: String

  init(_ segment: String) {
    lowercased = segment.lowercased()
  }

  /// `.` or an ASCII case-insensitive match for `%2e`.
  var isSingleDot: Bool {
    lowercased == "." || lowercased == "%2e"
  }

  /// `..` or an ASCII case-insensitive match for `.%2e`, `%2e.`, or `%2e%2e`.
  var isDoubleDot: Bool {
    lowercased == ".." || lowercased == ".%2e" || lowercased == "%2e." || lowercased == "%2e%2e"
  }
}
