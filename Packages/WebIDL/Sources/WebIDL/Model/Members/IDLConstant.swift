/// A constant. https://webidl.spec.whatwg.org/#idl-constants
public struct IDLConstant: Sendable, Codable, Hashable {
  public var name: String
  public var type: IDLType
  public var value: IDLConstantValue
  public var extendedAttributes: [IDLExtendedAttribute]
  public var location: SourceLocation

  public init(
    name: String,
    type: IDLType,
    value: IDLConstantValue,
    extendedAttributes: [IDLExtendedAttribute] = [],
    location: SourceLocation
  ) {
    self.name = name
    self.type = type
    self.value = value
    self.extendedAttributes = extendedAttributes
    self.location = location
  }
}

/// A constructor operation. https://webidl.spec.whatwg.org/#idl-constructors
public struct IDLConstructor: Sendable, Codable, Hashable {
  public var arguments: [IDLArgument]
  public var extendedAttributes: [IDLExtendedAttribute]
  public var location: SourceLocation

  public init(
    arguments: [IDLArgument],
    extendedAttributes: [IDLExtendedAttribute] = [],
    location: SourceLocation
  ) {
    self.arguments = arguments
    self.extendedAttributes = extendedAttributes
    self.location = location
  }
}

/// `stringifier;`, a stringifier whose behavior is given in prose.
/// https://webidl.spec.whatwg.org/#idl-stringifiers
public struct IDLStringifier: Sendable, Codable, Hashable {
  public var extendedAttributes: [IDLExtendedAttribute]
  public var location: SourceLocation

  public init(extendedAttributes: [IDLExtendedAttribute] = [], location: SourceLocation) {
    self.extendedAttributes = extendedAttributes
    self.location = location
  }
}
