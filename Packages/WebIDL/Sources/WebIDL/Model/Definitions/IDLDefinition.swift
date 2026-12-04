/// A definition at the top level of an IDL fragment.
///
/// https://webidl.spec.whatwg.org/#dfn-definition
public enum IDLDefinition: Sendable, Codable, Hashable {
  case callbackFunction(IDLCallbackFunction)
  case callbackInterface(IDLCallbackInterface)
  case dictionary(IDLDictionary)
  case enumeration(IDLEnumeration)
  case includes(IDLIncludes)
  case interface(IDLInterface)
  case interfaceMixin(IDLInterfaceMixin)
  case namespace(IDLNamespace)
  case typedef(IDLTypedef)

  /// The identifier the definition declares, or for an includes statement, the interface it
  /// adds to.
  public var name: String {
    switch self {
    case .callbackFunction(let definition): definition.name
    case .callbackInterface(let definition): definition.name
    case .dictionary(let definition): definition.name
    case .enumeration(let definition): definition.name
    case .includes(let definition): definition.interface
    case .interface(let definition): definition.name
    case .interfaceMixin(let definition): definition.name
    case .namespace(let definition): definition.name
    case .typedef(let definition): definition.name
    }
  }

  public var extendedAttributes: [IDLExtendedAttribute] {
    switch self {
    case .callbackFunction(let definition): definition.extendedAttributes
    case .callbackInterface(let definition): definition.extendedAttributes
    case .dictionary(let definition): definition.extendedAttributes
    case .enumeration(let definition): definition.extendedAttributes
    case .includes(let definition): definition.extendedAttributes
    case .interface(let definition): definition.extendedAttributes
    case .interfaceMixin(let definition): definition.extendedAttributes
    case .namespace(let definition): definition.extendedAttributes
    case .typedef(let definition): definition.extendedAttributes
    }
  }

  public var location: SourceLocation {
    switch self {
    case .callbackFunction(let definition): definition.location
    case .callbackInterface(let definition): definition.location
    case .dictionary(let definition): definition.location
    case .enumeration(let definition): definition.location
    case .includes(let definition): definition.location
    case .interface(let definition): definition.location
    case .interfaceMixin(let definition): definition.location
    case .namespace(let definition): definition.location
    case .typedef(let definition): definition.location
    }
  }
}
