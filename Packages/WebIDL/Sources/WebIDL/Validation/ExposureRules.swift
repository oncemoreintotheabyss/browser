/// The rules on [Exposed]: interfaces and namespaces have it, and it names global interfaces.
/// https://webidl.spec.whatwg.org/#Exposed
struct ExposureRules: ValidationRule {
  func diagnostics(in model: IDLModel) -> [IDLDiagnostic] {
    var found: [IDLDiagnostic] = []
    // "Interfaces must be annotated with an [Exposed] extended attribute."
    for interface in model.sortedInterfaces
    where interface.extendedAttributes.named("Exposed") == nil {
      found.append(
        .error(
          "missing-exposed", "interface \(interface.name) needs [Exposed]", at: interface.location))
    }
    // "Namespaces must be annotated with the [Exposed] extended attribute."
    for namespace in model.namespaces.values.sorted(by: { $0.name < $1.name })
    where namespace.extendedAttributes.named("Exposed") == nil {
      found.append(
        .error(
          "missing-exposed", "namespace \(namespace.name) needs [Exposed]", at: namespace.location))
    }
    // "Each of the identifiers mentioned must be a global name of some interface and be unique."
    let globalNames = Self.globalNames(in: model)
    for occurrence in model.extendedAttributeOccurrences()
    where occurrence.attribute.name == "Exposed" {
      let names: [String]
      switch occurrence.attribute.value {
      case .identifier(let name): names = [name]
      case .identifierList(let list): names = list
      default: continue
      }
      for name in names where !globalNames.contains(name) {
        found.append(
          .error(
            "unknown-global", "[Exposed=\(name)]: \(name) is not a global name",
            at: occurrence.attribute.location))
      }
      if Set(names).count != names.count {
        found.append(
          .error(
            "duplicate-global", "[Exposed] names a global twice", at: occurrence.attribute.location)
        )
      }
    }
    return found
  }

  /// The global names of every interface with [Global]: the identifier or identifiers it takes.
  /// https://webidl.spec.whatwg.org/#Global
  static func globalNames(in model: IDLModel) -> Set<String> {
    var names: Set<String> = []
    for interface in model.interfaces.values {
      let attributes =
        interface.extendedAttributes + interface.partials.flatMap(\.extendedAttributes)
      guard let global = attributes.named("Global") else { continue }
      switch global.value {
      case .identifier(let name): names.insert(name)
      case .identifierList(let list): names.formUnion(list)
      default: break
      }
    }
    return names
  }
}
