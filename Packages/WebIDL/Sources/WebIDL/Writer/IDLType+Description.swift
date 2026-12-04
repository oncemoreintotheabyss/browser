/// IDL text for types, extended attributes, arguments and values, written the way the
/// specifications write them.
extension IDLType: CustomStringConvertible {
  public var description: String {
    let annotations = extendedAttributes.isEmpty ? "" : "\(extendedAttributes.idlText) "
    return annotations + kindDescription + (isNullable ? "?" : "")
  }

  private var kindDescription: String {
    switch kind {
    case .any: "any"
    case .asyncSequence(let type): "async_sequence<\(type)>"
    case .bufferRelated(let type): type.rawValue
    case .frozenArray(let type): "FrozenArray<\(type)>"
    case .named(let name): IDLIdentifier.escaped(name)
    case .object: "object"
    case .observableArray(let type): "ObservableArray<\(type)>"
    case .primitive(let type): type.rawValue
    case .promise(let type): "Promise<\(type)>"
    case .record(let key, let value): "record<\(key.rawValue), \(value)>"
    case .sequence(let type): "sequence<\(type)>"
    case .string(let type): type.rawValue
    case .symbol: "symbol"
    case .undefined: "undefined"
    case .union(let members): "(" + members.map(\.description).joined(separator: " or ") + ")"
    }
  }
}

extension [IDLExtendedAttribute] {
  /// `[A, B=c]`.
  public var idlText: String { "[" + map(\.description).joined(separator: ", ") + "]" }
}

extension IDLExtendedAttribute: CustomStringConvertible {
  public var description: String {
    switch value {
    case .none: name
    case .argumentList(let arguments): "\(name)(\(arguments.idlText))"
    case .decimal(let text), .identifier(let text), .integer(let text): "\(name)=\(text)"
    case .identifierList(let items), .integerList(let items):
      "\(name)=(\(items.joined(separator: ",")))"
    case .namedArgumentList(let function, let arguments):
      "\(name)=\(function)(\(arguments.idlText))"
    case .string(let text): "\(name)=\"\(text)\""
    case .unrecognized(let tokens): tokens.joined(separator: " ")
    case .wildcard: "\(name)=*"
    }
  }
}

extension [IDLArgument] {
  /// `long a, optional DOMString b = ""`.
  public var idlText: String { map(\.description).joined(separator: ", ") }
}

extension IDLArgument: CustomStringConvertible {
  public var description: String {
    var text = extendedAttributes.isEmpty ? "" : "\(extendedAttributes.idlText) "
    if isOptional {
      text += "optional "
    }
    text += type.description + (isVariadic ? "... " : " ")
    text += IDLIdentifier.escaped(name, allowing: GrammarParser.argumentNameKeywords)
    if let defaultValue {
      text += " = \(defaultValue)"
    }
    return text
  }
}

extension IDLConstantValue: CustomStringConvertible {
  public var description: String {
    switch self {
    case .boolean(let value): value ? "true" : "false"
    case .decimal(let text), .integer(let text): text
    case .infinity(let isNegative): isNegative ? "-Infinity" : "Infinity"
    case .notANumber: "NaN"
    }
  }
}

extension IDLDefaultValue: CustomStringConvertible {
  public var description: String {
    switch self {
    case .constant(let value): value.description
    case .emptyDictionary: "{}"
    case .emptySequence: "[]"
    case .null: "null"
    case .string(let text): "\"\(text)\""
    case .undefined: "undefined"
    }
  }
}
