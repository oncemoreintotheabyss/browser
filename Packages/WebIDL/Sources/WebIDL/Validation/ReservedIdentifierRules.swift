/// "The identifier of any of the abovementioned IDL constructs (except operation arguments) must
/// not be "constructor", "toString", or begin with a U+005F (_)."
/// https://webidl.spec.whatwg.org/#idl-names
struct ReservedIdentifierRules: ValidationRule {
  func diagnostics(in model: IDLModel) -> [IDLDiagnostic] {
    var found: [IDLDiagnostic] = []
    var named: [(String, SourceLocation)] = []
    named += model.interfaces.values.map { ($0.name, $0.location) }
    named += model.interfaceMixins.values.map { ($0.name, $0.location) }
    named += model.namespaces.values.map { ($0.name, $0.location) }
    named += model.callbackInterfaces.values.map { ($0.name, $0.location) }
    named += model.callbackFunctions.values.map { ($0.name, $0.location) }
    named += model.enumerations.values.map { ($0.name, $0.location) }
    named += model.typedefs.values.map { ($0.name, $0.location) }
    for dictionary in model.dictionaries.values {
      named.append((dictionary.name, dictionary.location))
      named += dictionary.members.map { ($0.name, $0.location) }
    }
    for declared in model.declaredMembers() {
      if let name = declared.member.name {
        named.append((name, declared.member.location))
      }
    }
    for (name, location) in named where Self.isReserved(name) {
      found.append(.error("reserved-identifier", "\(name) is a reserved identifier", at: location))
    }
    return found
  }

  static func isReserved(_ name: String) -> Bool {
    name == "constructor" || name == "toString" || name.hasPrefix("_")
  }
}
