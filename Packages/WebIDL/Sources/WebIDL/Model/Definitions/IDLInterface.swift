/// An interface, or a partial interface. https://webidl.spec.whatwg.org/#idl-interfaces
public struct IDLInterface: Sendable, Codable, Hashable {
  public var name: String

  /// The interface this one inherits from. Always absent on a partial interface.
  public var inheritance: String?

  public var members: [IDLMember]
  public var isPartial: Bool
  public var extendedAttributes: [IDLExtendedAttribute]
  public var location: SourceLocation

  public init(
    name: String,
    inheritance: String? = nil,
    members: [IDLMember],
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

/// An interface mixin, or a partial one. https://webidl.spec.whatwg.org/#idl-interface-mixins
public struct IDLInterfaceMixin: Sendable, Codable, Hashable {
  public var name: String
  public var members: [IDLMember]
  public var isPartial: Bool
  public var extendedAttributes: [IDLExtendedAttribute]
  public var location: SourceLocation

  public init(
    name: String,
    members: [IDLMember],
    isPartial: Bool = false,
    extendedAttributes: [IDLExtendedAttribute] = [],
    location: SourceLocation
  ) {
    self.name = name
    self.members = members
    self.isPartial = isPartial
    self.extendedAttributes = extendedAttributes
    self.location = location
  }
}

/// `A includes B;`. https://webidl.spec.whatwg.org/#include
public struct IDLIncludes: Sendable, Codable, Hashable {
  /// The interface the mixin's members are added to.
  public var interface: String

  public var mixin: String
  public var extendedAttributes: [IDLExtendedAttribute]
  public var location: SourceLocation

  public init(
    interface: String,
    mixin: String,
    extendedAttributes: [IDLExtendedAttribute] = [],
    location: SourceLocation
  ) {
    self.interface = interface
    self.mixin = mixin
    self.extendedAttributes = extendedAttributes
    self.location = location
  }
}

/// A callback interface. https://webidl.spec.whatwg.org/#idl-callback-interfaces
public struct IDLCallbackInterface: Sendable, Codable, Hashable {
  public var name: String

  /// Constants and regular operations only.
  public var members: [IDLMember]

  public var extendedAttributes: [IDLExtendedAttribute]
  public var location: SourceLocation

  public init(
    name: String,
    members: [IDLMember],
    extendedAttributes: [IDLExtendedAttribute] = [],
    location: SourceLocation
  ) {
    self.name = name
    self.members = members
    self.extendedAttributes = extendedAttributes
    self.location = location
  }
}

/// A namespace, or a partial one. https://webidl.spec.whatwg.org/#idl-namespaces
public struct IDLNamespace: Sendable, Codable, Hashable {
  public var name: String

  /// Constants, read only attributes and regular operations only.
  public var members: [IDLMember]

  public var isPartial: Bool
  public var extendedAttributes: [IDLExtendedAttribute]
  public var location: SourceLocation

  public init(
    name: String,
    members: [IDLMember],
    isPartial: Bool = false,
    extendedAttributes: [IDLExtendedAttribute] = [],
    location: SourceLocation
  ) {
    self.name = name
    self.members = members
    self.isPartial = isPartial
    self.extendedAttributes = extendedAttributes
    self.location = location
  }
}
