/// A document type declaration's name and external identifiers
/// (https://www.w3.org/TR/xml/#NT-doctypedecl). Its internal subset is read, not handed out.
public struct XMLDocumentType: Equatable, Sendable {
  /// The root element's name, as the declaration gives it.
  public var name: String
  /// The public identifier, when there is one.
  public var publicIdentifier: String?
  /// The system identifier, when there is one. XMLSyntax never loads it.
  public var systemIdentifier: String?

  public init(name: String, publicIdentifier: String? = nil, systemIdentifier: String? = nil) {
    self.name = name
    self.publicIdentifier = publicIdentifier
    self.systemIdentifier = systemIdentifier
  }
}
