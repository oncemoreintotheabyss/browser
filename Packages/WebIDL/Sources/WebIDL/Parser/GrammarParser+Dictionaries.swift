/// Dictionaries, enumerations and typedefs.
extension GrammarParser {
  /// https://webidl.spec.whatwg.org/#prod-Dictionary
  mutating func parseDictionary(
    extendedAttributes: [IDLExtendedAttribute]
  ) throws(IDLSyntaxError) -> IDLDictionary {
    try expect("dictionary")
    let location = current.location
    let name = try expectIdentifier()
    let inheritance = try parseInheritance()
    try expect("{")
    let members = try parseDictionaryMembers()
    try expect("}")
    try expect(";")
    return IDLDictionary(
      name: name,
      inheritance: inheritance,
      members: members,
      extendedAttributes: extendedAttributes,
      location: location
    )
  }

  /// https://webidl.spec.whatwg.org/#prod-PartialDictionary
  mutating func parsePartialDictionary(
    extendedAttributes: [IDLExtendedAttribute]
  ) throws(IDLSyntaxError) -> IDLDictionary {
    try expect("dictionary")
    let location = current.location
    let name = try expectIdentifier()
    try expect("{")
    let members = try parseDictionaryMembers()
    try expect("}")
    try expect(";")
    return IDLDictionary(
      name: name,
      members: members,
      isPartial: true,
      extendedAttributes: extendedAttributes,
      location: location
    )
  }

  /// https://webidl.spec.whatwg.org/#prod-DictionaryMembers,
  /// https://webidl.spec.whatwg.org/#prod-DictionaryMember
  /// and https://webidl.spec.whatwg.org/#prod-DictionaryMemberRest
  private mutating func parseDictionaryMembers() throws(IDLSyntaxError) -> [IDLDictionaryMember] {
    var members: [IDLDictionaryMember] = []
    while !at("}") && !isAtEnd {
      let extendedAttributes = try parseExtendedAttributeList()
      let isRequired = consume("required")
      let type = isRequired ? try parseTypeWithExtendedAttributes() : try parseType()
      let location = current.location
      let name = try expectIdentifier()
      let defaultValue = isRequired ? nil : try parseDefault()
      try expect(";")
      members.append(
        IDLDictionaryMember(
          name: name,
          type: type,
          isRequired: isRequired,
          defaultValue: defaultValue,
          extendedAttributes: extendedAttributes,
          location: location
        ))
    }
    return members
  }

  /// https://webidl.spec.whatwg.org/#prod-Enum,
  /// https://webidl.spec.whatwg.org/#prod-EnumValueList,
  /// https://webidl.spec.whatwg.org/#prod-EnumValueListComma
  /// and https://webidl.spec.whatwg.org/#prod-EnumValueListString
  mutating func parseEnum(
    extendedAttributes: [IDLExtendedAttribute]
  ) throws(IDLSyntaxError) -> IDLEnumeration {
    try expect("enum")
    let location = current.location
    let name = try expectIdentifier()
    try expect("{")
    var values = [try parseString()]
    while consume(",") && current.kind == .string {
      values.append(try parseString())
    }
    try expect("}")
    try expect(";")
    return IDLEnumeration(
      name: name,
      values: values,
      extendedAttributes: extendedAttributes,
      location: location
    )
  }

  private mutating func parseString() throws(IDLSyntaxError) -> String {
    guard current.kind == .string else { throw unexpected(expected: "a string") }
    return Self.stringValue(advance().text)
  }

  /// https://webidl.spec.whatwg.org/#prod-Typedef
  mutating func parseTypedef(
    extendedAttributes: [IDLExtendedAttribute]
  ) throws(IDLSyntaxError) -> IDLTypedef {
    try expect("typedef")
    let type = try parseTypeWithExtendedAttributes()
    let location = current.location
    let name = try expectIdentifier()
    try expect(";")
    return IDLTypedef(
      name: name,
      type: type,
      extendedAttributes: extendedAttributes,
      location: location
    )
  }
}
