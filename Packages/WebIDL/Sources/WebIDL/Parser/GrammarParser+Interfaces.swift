/// Interfaces, interface mixins, callback interfaces, namespaces, partials and includes.
extension GrammarParser {
  /// The `"interface" InterfaceOrMixin` alternative of
  /// https://webidl.spec.whatwg.org/#prod-CallbackOrInterfaceOrMixin
  /// and https://webidl.spec.whatwg.org/#prod-InterfaceOrMixin
  mutating func parseInterfaceOrMixin(
    extendedAttributes: [IDLExtendedAttribute]
  ) throws(IDLSyntaxError) -> IDLDefinition {
    try expect("interface")
    if at("mixin") {
      return .interfaceMixin(
        try parseMixinRest(isPartial: false, extendedAttributes: extendedAttributes))
    }
    return .interface(try parseInterfaceRest(extendedAttributes: extendedAttributes))
  }

  /// https://webidl.spec.whatwg.org/#prod-InterfaceRest
  private mutating func parseInterfaceRest(
    extendedAttributes: [IDLExtendedAttribute]
  ) throws(IDLSyntaxError) -> IDLInterface {
    let location = current.location
    let name = try expectIdentifier()
    let inheritance = try parseInheritance()
    try expect("{")
    let members = try parseInterfaceMembers(isPartial: false)
    try expect("}")
    try expect(";")
    return IDLInterface(
      name: name,
      inheritance: inheritance,
      members: members,
      extendedAttributes: extendedAttributes,
      location: location
    )
  }

  /// https://webidl.spec.whatwg.org/#prod-Partial
  /// and https://webidl.spec.whatwg.org/#prod-PartialDefinition
  mutating func parsePartial(
    extendedAttributes: [IDLExtendedAttribute]
  ) throws(IDLSyntaxError) -> IDLDefinition {
    try expect("partial")
    if at("dictionary") {
      return .dictionary(try parsePartialDictionary(extendedAttributes: extendedAttributes))
    }
    if at("namespace") {
      return .namespace(try parseNamespace(isPartial: true, extendedAttributes: extendedAttributes))
    }
    try expect("interface")
    // https://webidl.spec.whatwg.org/#prod-PartialInterfaceOrPartialMixin
    if at("mixin") {
      return .interfaceMixin(
        try parseMixinRest(isPartial: true, extendedAttributes: extendedAttributes))
    }
    return .interface(try parsePartialInterfaceRest(extendedAttributes: extendedAttributes))
  }

  /// https://webidl.spec.whatwg.org/#prod-PartialInterfaceRest
  private mutating func parsePartialInterfaceRest(
    extendedAttributes: [IDLExtendedAttribute]
  ) throws(IDLSyntaxError) -> IDLInterface {
    let location = current.location
    let name = try expectIdentifier()
    try expect("{")
    let members = try parseInterfaceMembers(isPartial: true)
    try expect("}")
    try expect(";")
    return IDLInterface(
      name: name,
      members: members,
      isPartial: true,
      extendedAttributes: extendedAttributes,
      location: location
    )
  }

  /// https://webidl.spec.whatwg.org/#prod-Inheritance
  mutating func parseInheritance() throws(IDLSyntaxError) -> String? {
    guard consume(":") else { return nil }
    return try expectIdentifier()
  }

  /// https://webidl.spec.whatwg.org/#prod-MixinRest
  private mutating func parseMixinRest(
    isPartial: Bool,
    extendedAttributes: [IDLExtendedAttribute]
  ) throws(IDLSyntaxError) -> IDLInterfaceMixin {
    try expect("mixin")
    let location = current.location
    let name = try expectIdentifier()
    try expect("{")
    let members = try parseMixinMembers()
    try expect("}")
    try expect(";")
    return IDLInterfaceMixin(
      name: name,
      members: members,
      isPartial: isPartial,
      extendedAttributes: extendedAttributes,
      location: location
    )
  }

  /// https://webidl.spec.whatwg.org/#prod-IncludesStatement
  mutating func parseIncludesStatement(
    extendedAttributes: [IDLExtendedAttribute]
  ) throws(IDLSyntaxError) -> IDLIncludes {
    let location = current.location
    let interface = try expectIdentifier()
    try expect("includes")
    let mixin = try expectIdentifier()
    try expect(";")
    return IDLIncludes(
      interface: interface,
      mixin: mixin,
      extendedAttributes: extendedAttributes,
      location: location
    )
  }

  /// The `"callback"` alternative of https://webidl.spec.whatwg.org/#prod-CallbackOrInterfaceOrMixin
  /// and https://webidl.spec.whatwg.org/#prod-CallbackRestOrInterface
  mutating func parseCallbackRestOrInterface(
    extendedAttributes: [IDLExtendedAttribute]
  ) throws(IDLSyntaxError) -> IDLDefinition {
    try expect("callback")
    guard consume("interface") else {
      return .callbackFunction(try parseCallbackRest(extendedAttributes: extendedAttributes))
    }
    let location = current.location
    let name = try expectIdentifier()
    try expect("{")
    let members = try parseCallbackInterfaceMembers()
    try expect("}")
    try expect(";")
    return .callbackInterface(
      IDLCallbackInterface(
        name: name,
        members: members,
        extendedAttributes: extendedAttributes,
        location: location
      ))
  }

  /// https://webidl.spec.whatwg.org/#prod-Namespace
  mutating func parseNamespace(
    isPartial: Bool,
    extendedAttributes: [IDLExtendedAttribute]
  ) throws(IDLSyntaxError) -> IDLNamespace {
    try expect("namespace")
    let location = current.location
    let name = try expectIdentifier()
    try expect("{")
    let members = try parseNamespaceMembers()
    try expect("}")
    try expect(";")
    return IDLNamespace(
      name: name,
      members: members,
      isPartial: isPartial,
      extendedAttributes: extendedAttributes,
      location: location
    )
  }
}
