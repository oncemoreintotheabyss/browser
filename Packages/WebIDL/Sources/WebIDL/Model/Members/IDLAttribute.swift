/// An attribute, regular or static, possibly read only, inherited or a stringifier.
///
/// https://webidl.spec.whatwg.org/#idl-attributes
public struct IDLAttribute: Sendable, Codable, Hashable {
  public var name: String
  public var type: IDLType
  public var isReadOnly: Bool

  /// https://webidl.spec.whatwg.org/#dfn-static-attribute
  public var isStatic: Bool

  /// Written `stringifier attribute`. https://webidl.spec.whatwg.org/#idl-stringifiers
  public var isStringifier: Bool

  /// Written `inherit attribute`. https://webidl.spec.whatwg.org/#dfn-inherit-getter
  public var inheritsGetter: Bool

  public var extendedAttributes: [IDLExtendedAttribute]
  public var location: SourceLocation

  public init(
    name: String,
    type: IDLType,
    isReadOnly: Bool = false,
    isStatic: Bool = false,
    isStringifier: Bool = false,
    inheritsGetter: Bool = false,
    extendedAttributes: [IDLExtendedAttribute] = [],
    location: SourceLocation
  ) {
    self.name = name
    self.type = type
    self.isReadOnly = isReadOnly
    self.isStatic = isStatic
    self.isStringifier = isStringifier
    self.inheritsGetter = inheritsGetter
    self.extendedAttributes = extendedAttributes
    self.location = location
  }
}
