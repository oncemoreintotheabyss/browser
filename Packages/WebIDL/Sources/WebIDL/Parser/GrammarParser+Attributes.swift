/// The keywords written before `attribute`.
struct AttributeModifiers {
  var inheritsGetter = false
  var isReadOnly = false
  var isStatic = false
  var isStringifier = false
}

/// Attributes, and the members that start with `readonly`, `inherit`, `static` or `stringifier`.
extension GrammarParser {
  /// https://webidl.spec.whatwg.org/#prod-AttributeRest
  mutating func parseAttributeRest(
    _ modifiers: AttributeModifiers,
    extendedAttributes: [IDLExtendedAttribute]
  ) throws(IDLSyntaxError) -> IDLAttribute {
    try expect("attribute")
    let type = try parseTypeWithExtendedAttributes()
    let location = current.location
    let name = try parseAttributeName()
    try expect(";")
    return IDLAttribute(
      name: name,
      type: type,
      isReadOnly: modifiers.isReadOnly,
      isStatic: modifiers.isStatic,
      isStringifier: modifiers.isStringifier,
      inheritsGetter: modifiers.inheritsGetter,
      extendedAttributes: extendedAttributes,
      location: location
    )
  }

  /// https://webidl.spec.whatwg.org/#prod-AttributeName
  /// and https://webidl.spec.whatwg.org/#prod-AttributeNameKeyword
  private mutating func parseAttributeName() throws(IDLSyntaxError) -> String {
    if consume("required") {
      return "required"
    }
    return try expectIdentifier()
  }

  /// https://webidl.spec.whatwg.org/#prod-OptionalReadOnly
  mutating func parseOptionalReadOnly() -> Bool {
    consume("readonly")
  }

  /// https://webidl.spec.whatwg.org/#prod-ReadOnlyMember
  /// and https://webidl.spec.whatwg.org/#prod-ReadOnlyMemberRest
  mutating func parseReadOnlyMember(
    extendedAttributes: [IDLExtendedAttribute]
  ) throws(IDLSyntaxError) -> IDLMember {
    try expect("readonly")
    if at("maplike") {
      return .maplike(
        try parseMaplikeRest(isReadOnly: true, extendedAttributes: extendedAttributes))
    }
    if at("setlike") {
      return .setlike(
        try parseSetlikeRest(isReadOnly: true, extendedAttributes: extendedAttributes))
    }
    var modifiers = AttributeModifiers()
    modifiers.isReadOnly = true
    return .attribute(try parseAttributeRest(modifiers, extendedAttributes: extendedAttributes))
  }

  /// https://webidl.spec.whatwg.org/#prod-InheritAttribute
  mutating func parseInheritAttribute(
    extendedAttributes: [IDLExtendedAttribute]
  ) throws(IDLSyntaxError) -> IDLAttribute {
    try expect("inherit")
    var modifiers = AttributeModifiers()
    modifiers.inheritsGetter = true
    return try parseAttributeRest(modifiers, extendedAttributes: extendedAttributes)
  }

  /// https://webidl.spec.whatwg.org/#prod-Stringifier
  /// and https://webidl.spec.whatwg.org/#prod-StringifierRest
  mutating func parseStringifier(
    extendedAttributes: [IDLExtendedAttribute]
  ) throws(IDLSyntaxError) -> IDLMember {
    let location = try expect("stringifier").location
    if consume(";") {
      return .stringifier(
        IDLStringifier(extendedAttributes: extendedAttributes, location: location))
    }
    var modifiers = AttributeModifiers()
    modifiers.isStringifier = true
    modifiers.isReadOnly = parseOptionalReadOnly()
    return .attribute(try parseAttributeRest(modifiers, extendedAttributes: extendedAttributes))
  }

  /// https://webidl.spec.whatwg.org/#prod-StaticMember
  /// and https://webidl.spec.whatwg.org/#prod-StaticMemberRest
  mutating func parseStaticMember(
    extendedAttributes: [IDLExtendedAttribute]
  ) throws(IDLSyntaxError) -> IDLMember {
    try expect("static")
    if at("readonly") || at("attribute") {
      var modifiers = AttributeModifiers()
      modifiers.isStatic = true
      modifiers.isReadOnly = parseOptionalReadOnly()
      return .attribute(try parseAttributeRest(modifiers, extendedAttributes: extendedAttributes))
    }
    var operation = try parseRegularOperation(extendedAttributes: extendedAttributes)
    operation.isStatic = true
    return .operation(operation)
  }
}
