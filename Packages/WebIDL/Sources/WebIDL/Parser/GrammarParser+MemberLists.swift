/// The member lists of interfaces, mixins, callback interfaces and namespaces. Each ends where
/// the `}` that closes its definition starts.
extension GrammarParser {
  /// https://webidl.spec.whatwg.org/#prod-InterfaceMembers,
  /// https://webidl.spec.whatwg.org/#prod-InterfaceMember,
  /// and https://webidl.spec.whatwg.org/#prod-PartialInterfaceMembers
  mutating func parseInterfaceMembers(isPartial: Bool) -> [IDLMember] {
    parseMembers { (parser: inout GrammarParser) throws(IDLSyntaxError) -> IDLMember in
      let extendedAttributes = try parser.parseExtendedAttributeList()
      if !isPartial && parser.at("constructor") {
        return .constructor(try parser.parseConstructor(extendedAttributes: extendedAttributes))
      }
      return try parser.parsePartialInterfaceMember(extendedAttributes: extendedAttributes)
    }
  }

  /// https://webidl.spec.whatwg.org/#prod-PartialInterfaceMember
  private mutating func parsePartialInterfaceMember(
    extendedAttributes: [IDLExtendedAttribute]
  ) throws(IDLSyntaxError) -> IDLMember {
    let symbol = current.kind == .symbol ? current.text : ""
    switch symbol {
    case "async_iterable":
      return .asyncIterable(try parseAsyncIterable(extendedAttributes: extendedAttributes))
    case "attribute":
      // https://webidl.spec.whatwg.org/#prod-ReadWriteAttribute
      return .attribute(
        try parseAttributeRest(AttributeModifiers(), extendedAttributes: extendedAttributes))
    case "const":
      return .constant(try parseConst(extendedAttributes: extendedAttributes))
    case "deleter", "getter", "setter":
      return .operation(try parseSpecialOperation(extendedAttributes: extendedAttributes))
    case "inherit":
      return .attribute(try parseInheritAttribute(extendedAttributes: extendedAttributes))
    case "iterable":
      return .iterable(try parseIterable(extendedAttributes: extendedAttributes))
    case "maplike":
      return .maplike(
        try parseMaplikeRest(isReadOnly: false, extendedAttributes: extendedAttributes))
    case "readonly":
      return try parseReadOnlyMember(extendedAttributes: extendedAttributes)
    case "setlike":
      return .setlike(
        try parseSetlikeRest(isReadOnly: false, extendedAttributes: extendedAttributes))
    case "static":
      return try parseStaticMember(extendedAttributes: extendedAttributes)
    case "stringifier":
      return try parseStringifier(extendedAttributes: extendedAttributes)
    default:
      return .operation(try parseRegularOperation(extendedAttributes: extendedAttributes))
    }
  }

  /// https://webidl.spec.whatwg.org/#prod-MixinMembers
  /// and https://webidl.spec.whatwg.org/#prod-MixinMember
  mutating func parseMixinMembers() -> [IDLMember] {
    parseMembers { (parser: inout GrammarParser) throws(IDLSyntaxError) -> IDLMember in
      let extendedAttributes = try parser.parseExtendedAttributeList()
      if parser.at("const") {
        return .constant(try parser.parseConst(extendedAttributes: extendedAttributes))
      }
      if parser.at("stringifier") {
        return try parser.parseStringifier(extendedAttributes: extendedAttributes)
      }
      if parser.at("readonly") || parser.at("attribute") {
        var modifiers = AttributeModifiers()
        modifiers.isReadOnly = parser.parseOptionalReadOnly()
        return .attribute(
          try parser.parseAttributeRest(modifiers, extendedAttributes: extendedAttributes))
      }
      return .operation(try parser.parseRegularOperation(extendedAttributes: extendedAttributes))
    }
  }

  /// https://webidl.spec.whatwg.org/#prod-CallbackInterfaceMembers
  /// and https://webidl.spec.whatwg.org/#prod-CallbackInterfaceMember
  mutating func parseCallbackInterfaceMembers() -> [IDLMember] {
    parseMembers { (parser: inout GrammarParser) throws(IDLSyntaxError) -> IDLMember in
      let extendedAttributes = try parser.parseExtendedAttributeList()
      if parser.at("const") {
        return .constant(try parser.parseConst(extendedAttributes: extendedAttributes))
      }
      return .operation(try parser.parseRegularOperation(extendedAttributes: extendedAttributes))
    }
  }

  /// https://webidl.spec.whatwg.org/#prod-NamespaceMembers
  /// and https://webidl.spec.whatwg.org/#prod-NamespaceMember
  mutating func parseNamespaceMembers() -> [IDLMember] {
    parseMembers { (parser: inout GrammarParser) throws(IDLSyntaxError) -> IDLMember in
      let extendedAttributes = try parser.parseExtendedAttributeList()
      if parser.at("const") {
        return .constant(try parser.parseConst(extendedAttributes: extendedAttributes))
      }
      if parser.consume("readonly") {
        var modifiers = AttributeModifiers()
        modifiers.isReadOnly = true
        return .attribute(
          try parser.parseAttributeRest(modifiers, extendedAttributes: extendedAttributes))
      }
      return .operation(try parser.parseRegularOperation(extendedAttributes: extendedAttributes))
    }
  }
}
