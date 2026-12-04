/// Interfaces and dictionaries inherit from a definition of their own kind, without cycles.
///
/// "An interface must not be declared such that its inheritance hierarchy has a cycle."
/// https://webidl.spec.whatwg.org/#idl-interfaces
/// "A dictionary must not be declared such that its inheritance hierarchy has a cycle."
/// https://webidl.spec.whatwg.org/#idl-dictionaries
struct InheritanceRules: ValidationRule {
  func diagnostics(in model: IDLModel) -> [IDLDiagnostic] {
    var found: [IDLDiagnostic] = []
    for interface in model.sortedInterfaces {
      guard let parent = interface.inheritance else { continue }
      if model.interfaces[parent] == nil {
        found.append(
          .error(
            "unknown-inheritance",
            "interface \(interface.name) inherits from \(parent), which is not an interface",
            at: interface.location))
      } else if Self.hasCycle(from: interface.name, parent: { model.interfaces[$0]?.inheritance }) {
        found.append(
          .error(
            "inheritance-cycle", "interface \(interface.name) inherits from itself",
            at: interface.location))
      }
    }
    for dictionary in model.sortedDictionaries {
      guard let parent = dictionary.inheritance else { continue }
      if model.dictionaries[parent] == nil {
        found.append(
          .error(
            "unknown-inheritance",
            "dictionary \(dictionary.name) inherits from \(parent), which is not a dictionary",
            at: dictionary.location))
      } else if Self.hasCycle(
        from: dictionary.name, parent: { model.dictionaries[$0]?.inheritance })
      {
        found.append(
          .error(
            "inheritance-cycle", "dictionary \(dictionary.name) inherits from itself",
            at: dictionary.location))
      }
    }
    return found
  }

  /// Whether following `parent` from `name` comes back to `name`.
  private static func hasCycle(from name: String, parent: (String) -> String?) -> Bool {
    var seen: Set<String> = []
    var current = parent(name)
    while let next = current {
      if next == name {
        return true
      }
      guard seen.insert(next).inserted else { return false }
      current = parent(next)
    }
    return false
  }
}
