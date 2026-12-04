/// The rules on typedefs. https://webidl.spec.whatwg.org/#idl-typedefs
struct TypedefRules: ValidationRule {
  func diagnostics(in model: IDLModel) -> [IDLDiagnostic] {
    var found: [IDLDiagnostic] = []
    for typedef in model.typedefs.values.sorted(by: { $0.name < $1.name }) {
      // "The Type must not be the identifier of the same or another typedef."
      if case .named(let name) = typedef.type.kind, model.typedefs[name] != nil {
        found.append(
          .error(
            "typedef-of-typedef", "typedef \(typedef.name) is another name for the typedef \(name)",
            at: typedef.location))
      }
      if Self.refersTo(typedef.name, from: typedef.type, model: model, visiting: []) {
        found.append(
          .error("typedef-cycle", "typedef \(typedef.name) refers to itself", at: typedef.location))
      }
    }
    return found
  }

  /// Whether `type`, its typedefs followed, mentions the typedef `target`.
  private static func refersTo(
    _ target: String,
    from type: IDLType,
    model: IDLModel,
    visiting: Set<String>
  ) -> Bool {
    type.selfAndNestedTypes.contains { nested in
      guard case .named(let name) = nested.kind, let typedef = model.typedefs[name] else {
        return false
      }
      if name == target {
        return true
      }
      guard !visiting.contains(name) else { return false }
      return refersTo(target, from: typedef.type, model: model, visiting: visiting.union([name]))
    }
  }
}
