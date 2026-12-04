/// A family of the specification's validity rules, checked over a merged model.
protocol ValidationRule: Sendable {
  func diagnostics(in model: IDLModel) -> [IDLDiagnostic]
}

/// Checks a merged model against every rule and reports every error, not just the first.
struct Validator {
  /// One entry per rule family, alphabetized.
  static let rules: [any ValidationRule] = [
    AnnotatedTypeRules(),
    ArgumentRules(),
    AttributeRules(),
    CallbackInterfaceRules(),
    ConstantRules(),
    DeclarationRules(),
    DictionaryRules(),
    DuplicateMemberRules(),
    ExposureRules(),
    ExtendedAttributeRules(),
    GlobalInterfaceRules(),
    InheritanceRules(),
    OperationRules(),
    OverloadRules(),
    ReservedIdentifierRules(),
    StringifierRules(),
    TypePositionRules(),
    TypeRules(),
    TypedefRules(),
  ]

  let model: IDLModel

  /// The diagnostics of every rule, without repeats, in source order.
  func diagnostics() -> [IDLDiagnostic] {
    var seen: Set<IDLDiagnostic> = []
    var unique: [IDLDiagnostic] = []
    for rule in Self.rules {
      for diagnostic in rule.diagnostics(in: model) where seen.insert(diagnostic).inserted {
        unique.append(diagnostic)
      }
    }
    return unique.sorted { first, second in
      let firstKey = (first.location.sourceName, first.location.line, first.location.column)
      let secondKey = (second.location.sourceName, second.location.line, second.location.column)
      return firstKey < secondKey
    }
  }
}

extension IDLDiagnostic {
  static func error(_ rule: String, _ message: String, at location: SourceLocation) -> Self {
    IDLDiagnostic(severity: .error, rule: rule, message: message, location: location)
  }

  static func warning(_ rule: String, _ message: String, at location: SourceLocation) -> Self {
    IDLDiagnostic(severity: .warning, rule: rule, message: message, location: location)
  }
}
