/// The components of a URL pattern, and of what it matches.
///
/// https://urlpattern.spec.whatwg.org/#url-pattern-struct
public enum URLPatternComponent: String, CaseIterable, Sendable {
  case hash
  case hostname
  case password
  case pathname
  case port
  case `protocol`
  case search
  case username
}

/// What `exec()` returns: the inputs given, and what each component matched.
///
/// https://urlpattern.spec.whatwg.org/#dictdef-urlpatternresult
public struct URLPatternMatch: Equatable, Sendable {
  public var inputs: [URLPatternInput]
  public var components: [URLPatternComponent: URLPatternComponentMatch]

  public init(
    inputs: [URLPatternInput], components: [URLPatternComponent: URLPatternComponentMatch]
  ) {
    self.inputs = inputs
    self.components = components
  }
}

/// What one component matched: its input, and its groups in the order the pattern names
/// them.
///
/// https://urlpattern.spec.whatwg.org/#dictdef-urlpatterncomponentresult
public struct URLPatternComponentMatch: Equatable, Sendable {
  public var input: String
  public var groups: [URLPatternGroup]

  public init(input: String, groups: [URLPatternGroup]) {
    self.input = input
    self.groups = groups
  }
}

/// One group of a component's match: its name, and its value, nil when the group took no
/// part in the match (`undefined` to a script).
public struct URLPatternGroup: Equatable, Sendable {
  public var name: String
  public var value: String?

  public init(name: String, value: String?) {
    self.name = name
    self.value = value
  }
}

/// Why a URL pattern could not be made or matched: the `TypeError` a script gets.
public struct URLPatternFailure: Error, Equatable, Sendable {
  public var message: String

  public init(message: String) {
    self.message = message
  }
}
