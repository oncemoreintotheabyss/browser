/// A syntax error, a validation error, or a warning, at a place in an IDL source.
public struct IDLDiagnostic: Sendable, Codable, Hashable, CustomStringConvertible {
  public enum Severity: String, Sendable, Codable, Hashable {
    /// The IDL does not conform to the specification.
    case error

    /// The IDL conforms, but uses something this package does not know, such as an extended
    /// attribute defined by another specification.
    case warning
  }

  public var severity: Severity

  /// A short, stable name for the rule that was broken, such as `syntax` or `duplicate-member`.
  public var rule: String

  public var message: String
  public var location: SourceLocation

  public init(
    severity: Severity = .error,
    rule: String,
    message: String,
    location: SourceLocation
  ) {
    self.severity = severity
    self.rule = rule
    self.message = message
    self.location = location
  }

  public var description: String { "\(location): \(severity.rawValue): \(message) [\(rule)]" }
}

/// The definitions parsed from one IDL source, and the syntax errors found in it.
public struct IDLFragment: Sendable, Codable, Hashable {
  public var sourceName: String

  /// The definitions that parsed, in source order. A definition with a syntax error is left out.
  public var definitions: [IDLDefinition]

  public var diagnostics: [IDLDiagnostic]

  public init(sourceName: String, definitions: [IDLDefinition], diagnostics: [IDLDiagnostic]) {
    self.sourceName = sourceName
    self.definitions = definitions
    self.diagnostics = diagnostics
  }
}
