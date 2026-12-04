/// The rules on callback interfaces. https://webidl.spec.whatwg.org/#idl-callback-interfaces
struct CallbackInterfaceRules: ValidationRule {
  func diagnostics(in model: IDLModel) -> [IDLDiagnostic] {
    var found: [IDLDiagnostic] = []
    for interface in model.callbackInterfaces.values.sorted(by: { $0.name < $1.name }) {
      // "Callback interfaces must define exactly one regular operation."
      let operationNames = Set(
        interface.members.compactMap { member -> String? in
          guard case .operation(let operation) = member else { return nil }
          return operation.name ?? ""
        })
      if operationNames.count != 1 {
        found.append(
          .error(
            "callback-interface-operation",
            "callback interface \(interface.name) must define exactly one regular operation",
            at: interface.location))
      }
      // "Callback interfaces which declare constants must be annotated with an [Exposed]
      // extended attribute."
      let hasConstants = interface.members.contains {
        if case .constant = $0 {
          return true
        }
        return false
      }
      if hasConstants && interface.extendedAttributes.named("Exposed") == nil {
        found.append(
          .error(
            "missing-exposed",
            "callback interface \(interface.name) declares constants, so it needs [Exposed]",
            at: interface.location))
      }
    }
    return found
  }
}
