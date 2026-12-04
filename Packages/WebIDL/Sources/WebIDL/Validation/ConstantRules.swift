/// The rules on constants. https://webidl.spec.whatwg.org/#idl-constants
struct ConstantRules: ValidationRule {
  func diagnostics(in model: IDLModel) -> [IDLDiagnostic] {
    var found: [IDLDiagnostic] = []
    for declared in model.declaredMembers() {
      guard case .constant(let constant) = declared.member else { continue }
      let place = "constant \(declared.ownerName).\(constant.name)"
      // "The identifier also must not be "length", "name" or "prototype"."
      if ["length", "name", "prototype"].contains(constant.name) {
        found.append(
          .error(
            "invalid-constant-name", "\(place) cannot be named \(constant.name)",
            at: constant.location))
      }
      // "The type of a constant must not be any type other than a primitive type. If an
      // identifier is used, it must reference a typedef whose type is a primitive type."
      let resolved = model.resolvingTypedefs(constant.type)
      guard case .primitive = resolved.kind, !resolved.isNullable else {
        found.append(
          .error(
            "invalid-constant-type",
            "\(place) has the type \(constant.type), which is not primitive", at: constant.location)
        )
        continue
      }
      if !DefaultValueCompatibility.accepts(constant.value, resolved) {
        found.append(
          .error(
            "invalid-constant-value", "\(place): \(constant.value) is not a value of \(resolved)",
            at: constant.location))
      }
    }
    return found
  }
}
