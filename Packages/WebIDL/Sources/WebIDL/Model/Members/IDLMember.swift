/// A member of an interface, interface mixin, callback interface or namespace.
///
/// https://webidl.spec.whatwg.org/#idl-members
public enum IDLMember: Sendable, Codable, Hashable {
  case asyncIterable(IDLAsyncIterable)
  case attribute(IDLAttribute)
  case constant(IDLConstant)
  case constructor(IDLConstructor)
  case iterable(IDLIterable)
  case maplike(IDLMaplike)
  case operation(IDLOperation)
  case setlike(IDLSetlike)

  /// `stringifier;`. A stringifier attribute is an `attribute` with `isStringifier` set.
  case stringifier(IDLStringifier)

  /// The identifier of a constant, attribute or regular operation.
  public var name: String? {
    switch self {
    case .attribute(let attribute): attribute.name
    case .constant(let constant): constant.name
    case .operation(let operation): operation.name
    case .asyncIterable, .constructor, .iterable, .maplike, .setlike, .stringifier: nil
    }
  }

  public var extendedAttributes: [IDLExtendedAttribute] {
    switch self {
    case .asyncIterable(let declaration): declaration.extendedAttributes
    case .attribute(let attribute): attribute.extendedAttributes
    case .constant(let constant): constant.extendedAttributes
    case .constructor(let constructor): constructor.extendedAttributes
    case .iterable(let declaration): declaration.extendedAttributes
    case .maplike(let declaration): declaration.extendedAttributes
    case .operation(let operation): operation.extendedAttributes
    case .setlike(let declaration): declaration.extendedAttributes
    case .stringifier(let stringifier): stringifier.extendedAttributes
    }
  }

  public var location: SourceLocation {
    switch self {
    case .asyncIterable(let declaration): declaration.location
    case .attribute(let attribute): attribute.location
    case .constant(let constant): constant.location
    case .constructor(let constructor): constructor.location
    case .iterable(let declaration): declaration.location
    case .maplike(let declaration): declaration.location
    case .operation(let operation): operation.location
    case .setlike(let declaration): declaration.location
    case .stringifier(let stringifier): stringifier.location
    }
  }
}
