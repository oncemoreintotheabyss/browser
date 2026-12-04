/// An extended attribute, such as `[Exposed=Window]`.
///
/// The grammar accepts any balanced token sequence as an extended attribute; the parser sorts
/// each into one of the syntaxes the specifications use.
/// https://webidl.spec.whatwg.org/#idl-extended-attributes
public struct IDLExtendedAttribute: Sendable, Codable, Hashable {
  public enum Value: Sendable, Codable, Hashable {
    /// `[Clamp]`. https://webidl.spec.whatwg.org/#prod-ExtendedAttributeNoArgs
    case none

    /// `[X(double a)]`. https://webidl.spec.whatwg.org/#prod-ExtendedAttributeArgList
    case argumentList([IDLArgument])

    /// `[X=1.5]`. https://webidl.spec.whatwg.org/#prod-ExtendedAttributeDecimal
    case decimal(String)

    /// `[PutForwards=name]`. https://webidl.spec.whatwg.org/#prod-ExtendedAttributeIdent
    case identifier(String)

    /// `[Exposed=(Window,Worker)]`. https://webidl.spec.whatwg.org/#prod-ExtendedAttributeIdentList
    case identifierList([String])

    /// `[X=1]`, with the integer as written. https://webidl.spec.whatwg.org/#prod-ExtendedAttributeInteger
    case integer(String)

    /// `[X=(1,2)]`. https://webidl.spec.whatwg.org/#prod-ExtendedAttributeIntegerList
    case integerList([String])

    /// `[LegacyFactoryFunction=Image(unsigned long width)]`.
    /// https://webidl.spec.whatwg.org/#prod-ExtendedAttributeNamedArgList
    case namedArgumentList(name: String, arguments: [IDLArgument])

    /// `[Reflect="name"]`, without the quotes. https://webidl.spec.whatwg.org/#prod-ExtendedAttributeString
    case string(String)

    /// A token sequence the grammar accepts that matches none of the syntaxes, as written.
    case unrecognized([String])

    /// `[Exposed=*]`. https://webidl.spec.whatwg.org/#prod-ExtendedAttributeWildcard
    case wildcard
  }

  /// The identifier the extended attribute starts with.
  public var name: String

  public var value: Value

  public var location: SourceLocation

  public init(name: String, value: Value, location: SourceLocation) {
    self.name = name
    self.value = value
    self.location = location
  }
}

extension [IDLExtendedAttribute] {
  /// The first extended attribute named `name`.
  public func named(_ name: String) -> IDLExtendedAttribute? {
    first { $0.name == name }
  }
}
