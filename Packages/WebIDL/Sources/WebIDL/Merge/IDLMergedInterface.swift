/// Where a member of a merged definition was declared.
public struct IDLMemberOrigin: Sendable, Codable, Hashable {
  public enum Kind: String, Sendable, Codable, Hashable {
    case interface
    case interfaceMixin
    case namespace
    case partialInterface
    case partialInterfaceMixin
    case partialNamespace
  }

  public var kind: Kind

  /// The identifier of the definition the member was declared in: the interface, namespace or
  /// mixin, not the interface a mixin was included in.
  public var name: String

  /// The extended attributes of that definition, which for a partial or a mixin apply to its
  /// members, such as `[SecureContext]` or `[Exposed]`.
  public var extendedAttributes: [IDLExtendedAttribute]

  public var location: SourceLocation

  public init(
    kind: Kind,
    name: String,
    extendedAttributes: [IDLExtendedAttribute],
    location: SourceLocation
  ) {
    self.kind = kind
    self.name = name
    self.extendedAttributes = extendedAttributes
    self.location = location
  }
}

/// A member of a merged definition, with where it was declared.
public struct IDLMergedMember: Sendable, Codable, Hashable {
  public var member: IDLMember
  public var origin: IDLMemberOrigin

  public init(member: IDLMember, origin: IDLMemberOrigin) {
    self.member = member
    self.origin = origin
  }
}

/// An interface with its partial interfaces and included mixins merged in.
///
/// https://webidl.spec.whatwg.org/#using-mixins-and-partials
public struct IDLMergedInterface: Sendable, Codable, Hashable {
  public var name: String
  public var inheritance: String?

  /// The extended attributes of the interface definition itself, not its partials.
  public var extendedAttributes: [IDLExtendedAttribute]

  /// The interface's own members, then each partial's in source order, then each included
  /// mixin's in the order of the includes statements.
  public var members: [IDLMergedMember]

  /// The mixins the interface includes, in the order of the includes statements.
  public var includedMixins: [String]

  /// The partial interfaces merged in, in source order, with their extended attributes.
  public var partials: [IDLMemberOrigin]

  public var location: SourceLocation

  public init(
    name: String,
    inheritance: String?,
    extendedAttributes: [IDLExtendedAttribute],
    members: [IDLMergedMember],
    includedMixins: [String] = [],
    partials: [IDLMemberOrigin] = [],
    location: SourceLocation
  ) {
    self.name = name
    self.inheritance = inheritance
    self.extendedAttributes = extendedAttributes
    self.members = members
    self.includedMixins = includedMixins
    self.partials = partials
    self.location = location
  }
}

/// A namespace or an interface mixin with its partials merged in.
public struct IDLMergedMemberContainer: Sendable, Codable, Hashable {
  public var name: String

  /// The extended attributes of the definition itself, not its partials.
  public var extendedAttributes: [IDLExtendedAttribute]

  public var members: [IDLMergedMember]

  /// The partial definitions merged in, in source order, with their extended attributes.
  public var partials: [IDLMemberOrigin]

  public var location: SourceLocation

  public init(
    name: String,
    extendedAttributes: [IDLExtendedAttribute],
    members: [IDLMergedMember],
    partials: [IDLMemberOrigin] = [],
    location: SourceLocation
  ) {
    self.name = name
    self.extendedAttributes = extendedAttributes
    self.members = members
    self.partials = partials
    self.location = location
  }
}
