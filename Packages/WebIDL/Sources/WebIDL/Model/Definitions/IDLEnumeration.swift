/// An enumeration. https://webidl.spec.whatwg.org/#idl-enums
public struct IDLEnumeration: Sendable, Codable, Hashable {
  public var name: String

  /// The enumeration values, without their quotes, in source order.
  public var values: [String]

  public var extendedAttributes: [IDLExtendedAttribute]
  public var location: SourceLocation

  public init(
    name: String,
    values: [String],
    extendedAttributes: [IDLExtendedAttribute] = [],
    location: SourceLocation
  ) {
    self.name = name
    self.values = values
    self.extendedAttributes = extendedAttributes
    self.location = location
  }
}

/// A typedef. https://webidl.spec.whatwg.org/#idl-typedefs
public struct IDLTypedef: Sendable, Codable, Hashable {
  public var name: String
  public var type: IDLType
  public var extendedAttributes: [IDLExtendedAttribute]
  public var location: SourceLocation

  public init(
    name: String,
    type: IDLType,
    extendedAttributes: [IDLExtendedAttribute] = [],
    location: SourceLocation
  ) {
    self.name = name
    self.type = type
    self.extendedAttributes = extendedAttributes
    self.location = location
  }
}

/// A callback function. https://webidl.spec.whatwg.org/#idl-callback-functions
public struct IDLCallbackFunction: Sendable, Codable, Hashable {
  public var name: String
  public var returnType: IDLType
  public var arguments: [IDLArgument]
  public var extendedAttributes: [IDLExtendedAttribute]
  public var location: SourceLocation

  public init(
    name: String,
    returnType: IDLType,
    arguments: [IDLArgument],
    extendedAttributes: [IDLExtendedAttribute] = [],
    location: SourceLocation
  ) {
    self.name = name
    self.returnType = returnType
    self.arguments = arguments
    self.extendedAttributes = extendedAttributes
    self.location = location
  }
}
