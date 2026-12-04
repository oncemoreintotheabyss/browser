/// The rules on stringifiers. https://webidl.spec.whatwg.org/#idl-stringifiers
struct StringifierRules: ValidationRule {
  func diagnostics(in model: IDLModel) -> [IDLDiagnostic] {
    var found: [IDLDiagnostic] = []
    for declared in model.declaredMembers() {
      guard case .attribute(let attribute) = declared.member, attribute.isStringifier else {
        continue
      }
      // "The stringifier keyword must not be placed on an attribute unless it is declared to be
      // of type DOMString or USVString. It also must not be placed on a static attribute."
      let resolved = model.resolvingTypedefs(attribute.type)
      let isString =
        !resolved.isNullable
        && (resolved.kind == .string(.domString) || resolved.kind == .string(.usvString))
      if !isString || attribute.isStatic {
        found.append(
          .error(
            "invalid-stringifier",
            "the stringifier attribute \(declared.ownerName).\(attribute.name) "
              + "must be a non-static DOMString or USVString",
            at: attribute.location))
      }
    }
    // "On a given interface, there must exist at most one stringifier."
    for interface in model.sortedInterfaces {
      let stringifiers = interface.members.filter { merged in
        switch merged.member {
        case .attribute(let attribute): attribute.isStringifier
        case .stringifier: true
        default: false
        }
      }
      for extra in stringifiers.dropFirst() {
        found.append(
          .error(
            "duplicate-stringifier", "interface \(interface.name) has more than one stringifier",
            at: extra.member.location))
      }
    }
    return found
  }
}
