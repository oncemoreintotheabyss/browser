/// `iterable<V>` or `iterable<K, V>`. https://webidl.spec.whatwg.org/#idl-iterable
public struct IDLIterable: Sendable, Codable, Hashable {
  /// Present for a pair iterator.
  public var keyType: IDLType?
  public var valueType: IDLType
  public var extendedAttributes: [IDLExtendedAttribute]
  public var location: SourceLocation

  public init(
    keyType: IDLType?,
    valueType: IDLType,
    extendedAttributes: [IDLExtendedAttribute] = [],
    location: SourceLocation
  ) {
    self.keyType = keyType
    self.valueType = valueType
    self.extendedAttributes = extendedAttributes
    self.location = location
  }
}

/// `async_iterable<V>` or `async_iterable<K, V>`, possibly with arguments.
/// https://webidl.spec.whatwg.org/#idl-async-iterable-declaration
public struct IDLAsyncIterable: Sendable, Codable, Hashable {
  /// Present for a pair asynchronously iterable declaration.
  public var keyType: IDLType?
  public var valueType: IDLType

  /// Present when the declaration is written with an argument list, even an empty one.
  public var arguments: [IDLArgument]?

  public var extendedAttributes: [IDLExtendedAttribute]
  public var location: SourceLocation

  public init(
    keyType: IDLType?,
    valueType: IDLType,
    arguments: [IDLArgument]?,
    extendedAttributes: [IDLExtendedAttribute] = [],
    location: SourceLocation
  ) {
    self.keyType = keyType
    self.valueType = valueType
    self.arguments = arguments
    self.extendedAttributes = extendedAttributes
    self.location = location
  }
}

/// `maplike<K, V>`. https://webidl.spec.whatwg.org/#idl-maplike
public struct IDLMaplike: Sendable, Codable, Hashable {
  public var keyType: IDLType
  public var valueType: IDLType
  public var isReadOnly: Bool
  public var extendedAttributes: [IDLExtendedAttribute]
  public var location: SourceLocation

  public init(
    keyType: IDLType,
    valueType: IDLType,
    isReadOnly: Bool,
    extendedAttributes: [IDLExtendedAttribute] = [],
    location: SourceLocation
  ) {
    self.keyType = keyType
    self.valueType = valueType
    self.isReadOnly = isReadOnly
    self.extendedAttributes = extendedAttributes
    self.location = location
  }
}

/// `setlike<V>`. https://webidl.spec.whatwg.org/#idl-setlike
public struct IDLSetlike: Sendable, Codable, Hashable {
  public var valueType: IDLType
  public var isReadOnly: Bool
  public var extendedAttributes: [IDLExtendedAttribute]
  public var location: SourceLocation

  public init(
    valueType: IDLType,
    isReadOnly: Bool,
    extendedAttributes: [IDLExtendedAttribute] = [],
    location: SourceLocation
  ) {
    self.valueType = valueType
    self.isReadOnly = isReadOnly
    self.extendedAttributes = extendedAttributes
    self.location = location
  }
}
