/// The member lists of interfaces, mixins, callback interfaces and namespaces. Each ends where
/// the `}` that closes its definition starts.
extension GrammarParser {
  /// https://webidl.spec.whatwg.org/#prod-InterfaceMembers,
  /// https://webidl.spec.whatwg.org/#prod-InterfaceMember,
  /// and https://webidl.spec.whatwg.org/#prod-PartialInterfaceMembers
  mutating func parseInterfaceMembers(isPartial: Bool) throws(IDLSyntaxError) -> [IDLMember] {
    var members: [IDLMember] = []
    while !at("}") && !isAtEnd {
      let extendedAttributes = try parseExtendedAttributeList()
      if !isPartial && at("constructor") {
        members.append(.constructor(try parseConstructor(extendedAttributes: extendedAttributes)))
      } else {
        members.append(try parsePartialInterfaceMember(extendedAttributes: extendedAttributes))
      }
    }
    return members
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
  mutating func parseMixinMembers() throws(IDLSyntaxError) -> [IDLMember] {
    var members: [IDLMember] = []
    while !at("}") && !isAtEnd {
      let extendedAttributes = try parseExtendedAttributeList()
      if at("const") {
        members.append(.constant(try parseConst(extendedAttributes: extendedAttributes)))
      } else if at("stringifier") {
        members.append(try parseStringifier(extendedAttributes: extendedAttributes))
      } else if at("readonly") || at("attribute") {
        var modifiers = AttributeModifiers()
        modifiers.isReadOnly = parseOptionalReadOnly()
        members.append(
          .attribute(try parseAttributeRest(modifiers, extendedAttributes: extendedAttributes)))
      } else {
        members.append(
          .operation(try parseRegularOperation(extendedAttributes: extendedAttributes)))
      }
    }
    return members
  }

  /// https://webidl.spec.whatwg.org/#prod-CallbackInterfaceMembers
  /// and https://webidl.spec.whatwg.org/#prod-CallbackInterfaceMember
  mutating func parseCallbackInterfaceMembers() throws(IDLSyntaxError) -> [IDLMember] {
    var members: [IDLMember] = []
    while !at("}") && !isAtEnd {
      let extendedAttributes = try parseExtendedAttributeList()
      if at("const") {
        members.append(.constant(try parseConst(extendedAttributes: extendedAttributes)))
      } else {
        members.append(
          .operation(try parseRegularOperation(extendedAttributes: extendedAttributes)))
      }
    }
    return members
  }

  /// https://webidl.spec.whatwg.org/#prod-NamespaceMembers
  /// and https://webidl.spec.whatwg.org/#prod-NamespaceMember
  mutating func parseNamespaceMembers() throws(IDLSyntaxError) -> [IDLMember] {
    var members: [IDLMember] = []
    while !at("}") && !isAtEnd {
      let extendedAttributes = try parseExtendedAttributeList()
      if at("const") {
        members.append(.constant(try parseConst(extendedAttributes: extendedAttributes)))
      } else if consume("readonly") {
        var modifiers = AttributeModifiers()
        modifiers.isReadOnly = true
        members.append(
          .attribute(try parseAttributeRest(modifiers, extendedAttributes: extendedAttributes)))
      } else {
        members.append(
          .operation(try parseRegularOperation(extendedAttributes: extendedAttributes)))
      }
    }
    return members
  }
}
