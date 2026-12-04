/// What [Global] forbids of an interface. https://webidl.spec.whatwg.org/#Global
struct GlobalInterfaceRules: ValidationRule {
  func diagnostics(in model: IDLModel) -> [IDLDiagnostic] {
    var found: [IDLDiagnostic] = []
    let globals = model.sortedInterfaces.filter { interface in
      (interface.extendedAttributes + interface.partials.flatMap(\.extendedAttributes)).named(
        "Global") != nil
    }
    let globalNames = Set(globals.map(\.name))
    for interface in globals {
      let place = "the global interface \(interface.name)"
      // "The interface must not define a constructor operation."
      for merged in interface.members {
        if case .constructor(let constructor) = merged.member {
          found.append(
            .error(
              "global-interface", "\(place) cannot have a constructor", at: constructor.location))
        }
        if case .operation(let operation) = merged.member,
          let problem = Self.specialProblem(operation)
        {
          found.append(
            .error("global-interface", "\(place) cannot have \(problem)", at: operation.location))
        }
      }
      // "The [LegacyFactoryFunction] and [Global] extended attributes must not be specified on
      // the same interface." "The interface must not also be declared with the
      // [LegacyOverrideBuiltIns] extended attribute."
      for name in ["LegacyFactoryFunction", "LegacyOverrideBuiltIns"] {
        if let attribute = interface.extendedAttributes.named(name) {
          found.append(
            .error("global-interface", "\(place) cannot have [\(name)]", at: attribute.location))
        }
      }
    }
    // "Any other interface must not inherit from it."
    for interface in model.sortedInterfaces {
      if let parent = interface.inheritance, globalNames.contains(parent) {
        found.append(
          .error(
            "global-interface",
            "interface \(interface.name) cannot inherit from the global interface \(parent)",
            at: interface.location))
      }
    }
    return found
  }

  /// "The interface must not define a named property setter. The interface must not define
  /// indexed property getters or setters."
  private static func specialProblem(_ operation: IDLOperation) -> String? {
    switch (operation.special, OperationRules.variety(of: operation)) {
    case (.setter, .named): "a named property setter"
    case (.getter, .indexed): "an indexed property getter"
    case (.setter, .indexed): "an indexed property setter"
    default: nil
    }
  }
}
