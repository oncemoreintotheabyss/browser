/// The XML declaration (https://www.w3.org/TR/xml/#NT-XMLDecl).
public struct XMLDeclaration: Equatable, Sendable {
  /// The version, such as `1.0`. A `1.x` other than `1.0` is parsed as XML 1.0.
  public var version: String
  /// The encoding name as written, when there is one.
  public var encoding: String?
  /// Whether the document says it is standalone, when it says.
  public var standalone: Bool?

  public init(version: String, encoding: String? = nil, standalone: Bool? = nil) {
    self.version = version
    self.encoding = encoding
    self.standalone = standalone
  }
}
