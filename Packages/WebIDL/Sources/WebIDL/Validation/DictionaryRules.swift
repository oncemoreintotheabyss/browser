/// The rules on dictionary members. https://webidl.spec.whatwg.org/#idl-dictionaries
struct DictionaryRules: ValidationRule {
  func diagnostics(in model: IDLModel) -> [IDLDiagnostic] {
    var found: [IDLDiagnostic] = []
    let compatibility = DefaultValueCompatibility(model: model)
    for dictionary in model.sortedDictionaries {
      for member in dictionary.members {
        if let value = member.defaultValue,
          let problem = compatibility.problem(with: value, for: member.type)
        {
          found.append(
            .error(
              "invalid-default-value",
              "the default value of \(dictionary.name).\(member.name): \(problem)",
              at: member.location))
        }
        if Self.includes(member.type, dictionary: dictionary.name, model: model, visiting: []) {
          found.append(
            .error(
              "dictionary-includes-itself",
              "the type of \(dictionary.name).\(member.name) includes the dictionary \(dictionary.name)",
              at: member.location))
        }
      }
    }
    return found
  }

  /// "A type includes a dictionary D if at least one of the following is true: the type is D;
  /// the type is a dictionary that inherits from D; the type is a nullable type whose inner type
  /// includes D; the type is a sequence type or frozen array whose element type includes D; the
  /// type is a union type, one of whose member types includes D; the type is a dictionary, one
  /// of whose members or inherited members has a type that includes D; the type is
  /// record<K, V> where V includes D."
  private static func includes(
    _ type: IDLType,
    dictionary target: String,
    model: IDLModel,
    visiting: Set<String>
  ) -> Bool {
    let resolved = model.resolvingTypedefs(type)
    switch resolved.kind {
    case .frozenArray(let element), .sequence(let element):
      return includes(element, dictionary: target, model: model, visiting: visiting)
    case .record(_, let value):
      return includes(value, dictionary: target, model: model, visiting: visiting)
    case .union(let members):
      return members.contains { includes($0, dictionary: target, model: model, visiting: visiting) }
    case .named(let name):
      guard let dictionary = model.dictionaries[name], !visiting.contains(name) else {
        return false
      }
      let chain = model.inheritanceChain(of: dictionary)
      if chain.contains(where: { $0.name == target }) {
        return true
      }
      let next = visiting.union([name])
      return chain.flatMap(\.members).contains {
        includes($0.type, dictionary: target, model: model, visiting: next)
      }
    default:
      return false
    }
  }
}
