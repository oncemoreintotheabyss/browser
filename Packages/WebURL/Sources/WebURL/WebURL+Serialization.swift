extension WebURL: CustomStringConvertible {
  /// The URL as a string. Parsing it again gives an equal `WebURL`.
  /// https://url.spec.whatwg.org/#concept-url-serializer
  public var serialized: String {
    serialized(excludingFragment: false)
  }

  /// The URL as a string, optionally without its fragment.
  /// https://url.spec.whatwg.org/#concept-url-serializer
  public func serialized(excludingFragment: Bool) -> String {
    var output = scheme + ":"
    if let host {
      output += "//"
      if includesCredentials {
        output += username
        if !password.isEmpty {
          output += ":" + password
        }
        output += "@"
      }
      output += host.serialized
      if let port {
        output += ":" + String(port)
      }
    } else if case .segments(let segments) = path, segments.count > 1, segments[0].isEmpty {
      // Keeps `web+demo:/.//not-a-host/` from turning into
      // `web+demo://not-a-host/` when it is parsed again.
      output += "/."
    }
    output += path.serialized
    if let query {
      output += "?" + query
    }
    if !excludingFragment, let fragment {
      output += "#" + fragment
    }
    return output
  }

  public var description: String {
    serialized
  }
}
