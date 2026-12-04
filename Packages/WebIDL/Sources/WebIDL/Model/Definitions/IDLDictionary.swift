/// A dictionary, or a partial dictionary. https://webidl.spec.whatwg.org/#idl-dictionaries
public struct IDLDictionary: Sendable, Codable, Hashable {
  public var name: String

  /// The dictionary this one inherits from. Always absent on a partial dictionary.
  public var inheritance: String?

  public var members: [IDLDictionaryMember]
  public var isPartial: Bool
  public var extendedAttributes: [IDLExtendedAttribute]
  public var location: SourceLocation

  public init(
    name: String,
    inheritance: String? = nil,
    members: [IDLDictionaryMember],
    isPartial: Bool = false,
    extendedAttributes: [IDLExtendedAttribute] = [],
    location: SourceLocation
  ) {
    self.name = name
    self.inheritance = inheritance
    self.members = members
    self.isPartial = isPartial
    self.extendedAttributes = extendedAttributes
    self.location = location
  }
}

/// A dictionary member. https://webidl.spec.whatwg.org/#dfn-dictionary-member
public struct IDLDictionaryMember: Sendable, Codable, Hashable {
  public var name: String
  public var type: IDLType

  /// https://webidl.spec.whatwg.org/#required-dictionary-member
  public var isRequired: Bool

  public var defaultValue: IDLDefaultValue?
  public var extendedAttributes: [IDLExtendedAttribute]
  public var location: SourceLocation

  public init(
    name: String,
    type: IDLType,
    isRequired: Bool = false,
    defaultValue: IDLDefaultValue? = nil,
    extendedAttributes: [IDLExtendedAttribute] = [],
    location: SourceLocation
  ) {
    self.name = name
    self.type = type
    self.isRequired = isRequired
    self.defaultValue = defaultValue
    self.extendedAttributes = extendedAttributes
    self.location = location
  }
}
