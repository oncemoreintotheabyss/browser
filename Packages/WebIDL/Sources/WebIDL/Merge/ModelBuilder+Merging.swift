/// Merging partial definitions and includes statements.
extension ModelBuilder {
  /// Appends a partial definition's members to the definition it extends.
  /// https://webidl.spec.whatwg.org/#dfn-partial-interface
  mutating func merge(_ partial: IDLDefinition) {
    switch partial {
    case .dictionary(let dictionary):
      guard model.dictionaries[dictionary.name] != nil else {
        return reportMissing("dictionary", partial)
      }
      model.dictionaries[dictionary.name]?.members += dictionary.members
    case .interface(let interface):
      guard model.interfaces[interface.name] != nil else {
        return reportMissing("interface", partial)
      }
      let origin = IDLMemberOrigin(
        kind: .partialInterface, name: interface.name,
        extendedAttributes: interface.extendedAttributes, location: interface.location)
      model.interfaces[interface.name]?.partials.append(origin)
      model.interfaces[interface.name]?.members += interface.members.map {
        IDLMergedMember(member: $0, origin: origin)
      }
    case .interfaceMixin(let mixin):
      guard model.interfaceMixins[mixin.name] != nil else {
        return reportMissing("interface mixin", partial)
      }
      let origin = IDLMemberOrigin(
        kind: .partialInterfaceMixin, name: mixin.name,
        extendedAttributes: mixin.extendedAttributes, location: mixin.location)
      model.interfaceMixins[mixin.name]?.partials.append(origin)
      model.interfaceMixins[mixin.name]?.members += mixin.members.map {
        IDLMergedMember(member: $0, origin: origin)
      }
    case .namespace(let namespace):
      guard model.namespaces[namespace.name] != nil else {
        return reportMissing("namespace", partial)
      }
      let origin = IDLMemberOrigin(
        kind: .partialNamespace, name: namespace.name,
        extendedAttributes: namespace.extendedAttributes, location: namespace.location)
      model.namespaces[namespace.name]?.partials.append(origin)
      model.namespaces[namespace.name]?.members += namespace.members.map {
        IDLMergedMember(member: $0, origin: origin)
      }
    case .callbackFunction, .callbackInterface, .enumeration, .includes, .typedef:
      break
    }
  }

  /// "The identifier of a partial interface definition must be the same as the identifier of an
  /// interface definition", and likewise for mixins, namespaces and dictionaries.
  private mutating func reportMissing(_ kind: String, _ partial: IDLDefinition) {
    report(
      "partial-without-definition",
      "partial \(kind) \(partial.name) extends no \(kind) of that name",
      at: partial.location)
  }

  /// Adds a mixin's members to an interface. https://webidl.spec.whatwg.org/#include
  mutating func include(_ statement: IDLIncludes) {
    guard model.interfaces[statement.interface] != nil else {
      return report(
        "includes-unknown-interface",
        "\(statement.interface) includes \(statement.mixin): \(statement.interface) is not an interface",
        at: statement.location)
    }
    guard let mixin = model.interfaceMixins[statement.mixin] else {
      return report(
        "includes-unknown-mixin",
        "\(statement.interface) includes \(statement.mixin): \(statement.mixin) is not an interface mixin",
        at: statement.location)
    }
    guard model.interfaces[statement.interface]?.includedMixins.contains(statement.mixin) == false
    else { return }
    model.interfaces[statement.interface]?.includedMixins.append(statement.mixin)
    model.interfaces[statement.interface]?.members += mixin.members
  }
}
