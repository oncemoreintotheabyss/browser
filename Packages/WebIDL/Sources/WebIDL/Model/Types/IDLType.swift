/// An IDL type, with its nullability and the extended attributes that annotate it.
///
/// https://webidl.spec.whatwg.org/#idl-types
public struct IDLType: Sendable, Codable, Hashable {
  public indirect enum Kind: Sendable, Codable, Hashable {
    /// https://webidl.spec.whatwg.org/#idl-any
    case any

    /// `async_sequence<T>`. https://webidl.spec.whatwg.org/#idl-async-iterable-type
    case asyncSequence(IDLType)

    /// https://webidl.spec.whatwg.org/#idl-buffer-source-types
    case bufferRelated(IDLBufferRelatedType)

    /// `FrozenArray<T>`. https://webidl.spec.whatwg.org/#idl-frozen-array
    case frozenArray(IDLType)

    /// An identifier naming an interface, callback interface, dictionary, enumeration, callback
    /// function or typedef, resolved only when definitions are merged.
    case named(String)

    /// https://webidl.spec.whatwg.org/#idl-object
    case object

    /// `ObservableArray<T>`. https://webidl.spec.whatwg.org/#idl-observable-array
    case observableArray(IDLType)

    case primitive(IDLPrimitiveType)

    /// `Promise<T>`. https://webidl.spec.whatwg.org/#idl-promise
    case promise(IDLType)

    /// `record<K, V>`. https://webidl.spec.whatwg.org/#idl-record
    case record(key: IDLStringType, value: IDLType)

    /// `sequence<T>`. https://webidl.spec.whatwg.org/#idl-sequence
    case sequence(IDLType)

    case string(IDLStringType)

    /// https://webidl.spec.whatwg.org/#idl-symbol
    case symbol

    /// https://webidl.spec.whatwg.org/#idl-undefined
    case undefined

    /// `(A or B)`, with its member types in source order. https://webidl.spec.whatwg.org/#idl-union
    case union([IDLType])
  }

  public var kind: Kind

  /// Whether the type is written with a trailing `?`. https://webidl.spec.whatwg.org/#idl-nullable-type
  public var isNullable: Bool

  /// The extended attributes of an annotated type. https://webidl.spec.whatwg.org/#idl-annotated-types
  public var extendedAttributes: [IDLExtendedAttribute]

  public init(
    _ kind: Kind,
    isNullable: Bool = false,
    extendedAttributes: [IDLExtendedAttribute] = []
  ) {
    self.kind = kind
    self.isNullable = isNullable
    self.extendedAttributes = extendedAttributes
  }
}
