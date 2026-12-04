/// An operation: regular, static, or special.
///
/// https://webidl.spec.whatwg.org/#idl-operations
public struct IDLOperation: Sendable, Codable, Hashable {
  /// https://webidl.spec.whatwg.org/#dfn-special-operation
  public enum Special: String, Sendable, Codable, Hashable {
    case deleter
    case getter
    case setter
  }

  /// Absent for a special operation declared without an identifier.
  public var name: String?

  public var returnType: IDLType
  public var arguments: [IDLArgument]
  public var special: Special?

  /// https://webidl.spec.whatwg.org/#dfn-static-operation
  public var isStatic: Bool

  public var extendedAttributes: [IDLExtendedAttribute]
  public var location: SourceLocation

  public init(
    name: String?,
    returnType: IDLType,
    arguments: [IDLArgument],
    special: Special? = nil,
    isStatic: Bool = false,
    extendedAttributes: [IDLExtendedAttribute] = [],
    location: SourceLocation
  ) {
    self.name = name
    self.returnType = returnType
    self.arguments = arguments
    self.special = special
    self.isStatic = isStatic
    self.extendedAttributes = extendedAttributes
    self.location = location
  }
}
