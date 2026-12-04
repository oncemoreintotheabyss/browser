/// IDL text for members, one line each, ending with `;`.
extension IDLMember: CustomStringConvertible {
  public var description: String {
    let annotations = extendedAttributes.isEmpty ? "" : "\(extendedAttributes.idlText) "
    return annotations + declaration + ";"
  }

  private var declaration: String {
    switch self {
    case .asyncIterable(let declaration):
      let arguments = declaration.arguments.map { "(\($0.idlText))" } ?? ""
      return "async_iterable<\(Self.typeArguments(declaration.keyType, declaration.valueType))>"
        + arguments
    case .attribute(let attribute): return Self.declaration(of: attribute)
    case .constant(let constant):
      return "const \(constant.type) \(IDLIdentifier.escaped(constant.name)) = \(constant.value)"
    case .constructor(let constructor): return "constructor(\(constructor.arguments.idlText))"
    case .iterable(let declaration):
      return "iterable<\(Self.typeArguments(declaration.keyType, declaration.valueType))>"
    case .maplike(let declaration):
      return (declaration.isReadOnly ? "readonly " : "")
        + "maplike<\(declaration.keyType), \(declaration.valueType)>"
    case .operation(let operation): return Self.declaration(of: operation)
    case .setlike(let declaration):
      return (declaration.isReadOnly ? "readonly " : "") + "setlike<\(declaration.valueType)>"
    case .stringifier: return "stringifier"
    }
  }

  private static func typeArguments(_ keyType: IDLType?, _ valueType: IDLType) -> String {
    guard let keyType else { return valueType.description }
    return "\(keyType), \(valueType)"
  }

  private static func declaration(of attribute: IDLAttribute) -> String {
    var words: [String] = []
    if attribute.isStatic {
      words.append("static")
    }
    if attribute.isStringifier {
      words.append("stringifier")
    }
    if attribute.inheritsGetter {
      words.append("inherit")
    }
    if attribute.isReadOnly {
      words.append("readonly")
    }
    // https://webidl.spec.whatwg.org/#prod-AttributeNameKeyword
    let name = IDLIdentifier.escaped(attribute.name, allowing: ["required"])
    words += ["attribute", attribute.type.description, name]
    return words.joined(separator: " ")
  }

  private static func declaration(of operation: IDLOperation) -> String {
    var words: [String] = []
    if operation.isStatic {
      words.append("static")
    }
    if let special = operation.special {
      words.append(special.rawValue)
    }
    words.append(operation.returnType.description)
    // https://webidl.spec.whatwg.org/#prod-OperationNameKeyword
    let name = operation.name.map { " " + IDLIdentifier.escaped($0, allowing: ["includes"]) } ?? ""
    return words.joined(separator: " ") + "\(name)(\(operation.arguments.idlText))"
  }
}

extension IDLDictionaryMember: CustomStringConvertible {
  public var description: String {
    var text = extendedAttributes.isEmpty ? "" : "\(extendedAttributes.idlText) "
    if isRequired {
      text += "required "
    }
    text += "\(type) \(IDLIdentifier.escaped(name))"
    if let defaultValue {
      text += " = \(defaultValue)"
    }
    return text + ";"
  }
}
