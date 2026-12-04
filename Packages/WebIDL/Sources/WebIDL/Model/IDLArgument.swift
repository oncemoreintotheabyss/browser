/// An argument of an operation, constructor, callback function or extended attribute.
///
/// https://webidl.spec.whatwg.org/#idl-operations
public struct IDLArgument: Sendable, Codable, Hashable {
  public var name: String
  public var type: IDLType
  public var isOptional: Bool

  /// Written with `...`. https://webidl.spec.whatwg.org/#dfn-variadic
  public var isVariadic: Bool

  public var defaultValue: IDLDefaultValue?
  public var extendedAttributes: [IDLExtendedAttribute]
  public var location: SourceLocation

  public init(
    name: String,
    type: IDLType,
    isOptional: Bool = false,
    isVariadic: Bool = false,
    defaultValue: IDLDefaultValue? = nil,
    extendedAttributes: [IDLExtendedAttribute] = [],
    location: SourceLocation
  ) {
    self.name = name
    self.type = type
    self.isOptional = isOptional
    self.isVariadic = isVariadic
    self.defaultValue = defaultValue
    self.extendedAttributes = extendedAttributes
    self.location = location
  }
}
