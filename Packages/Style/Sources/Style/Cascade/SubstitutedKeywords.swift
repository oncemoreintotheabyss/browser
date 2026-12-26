import CSSParser

/// The CSS-wide keywords that `var()` substitution makes of an element's declarations, for the
/// cascade to act on as if they were written directly: "If the result of substitution is a
/// CSS-wide keyword, the property behaves as if that keyword were its specified value" (CSS
/// Variables 1, section 3), and a rolling-back keyword rolls the cascade back.
///
/// Substitution needs the element's custom properties, so they are cascaded and resolved first,
/// without the keywords their own `var()`s make.
/// A custom property's value is never a lone CSS-wide keyword, so only a keyword written in a
/// declaration's own fallback can be one; a declaration without one is not substituted here.
struct SubstitutedKeywords {
  private let customProperties: [String: [CSSComponentValue]]

  /// Nil when no declaration has a CSS-wide keyword that substitution could leave alone.
  init?(_ matched: [MatchedDeclaration], computer: StyleComputer) {
    guard matched.contains(where: { Self.writtenValues(of: $0) != nil }) else { return nil }
    let custom = Cascade.cascadedValues(matched) { id in
      if case .custom = id { id } else { nil }
    }
    customProperties = computer.computeCustomProperties(custom)
  }

  /// The keyword `candidate` substitutes to, or nil when it is not one.
  func keyword(of candidate: MatchedDeclaration) -> CSSWideKeyword? {
    guard let values = Self.writtenValues(of: candidate),
      let substituted = VariableSubstitution.substitute(
        values, lookup: { customProperties[$0] })
    else { return nil }
    return CSSWideKeyword(substituted)
  }

  /// The component values of a declaration with a `var()` and a CSS-wide keyword among them.
  private static func writtenValues(of candidate: MatchedDeclaration) -> [CSSComponentValue]? {
    let values: [CSSComponentValue]
    switch candidate.declaration.value {
    case .unparsed(let unparsed): values = unparsed.values
    case .specified(.tokens(let tokens)): values = tokens
    default: return nil
    }
    guard DeclarationParser.containsVariableReference(values), containsKeyword(values) else {
      return nil
    }
    return values
  }

  private static func containsKeyword(_ values: [CSSComponentValue]) -> Bool {
    values.contains { value in
      switch value {
      case .block(let block): containsKeyword(block.value)
      case .function(let function): containsKeyword(function.value)
      case .token(let token):
        if case .identifier(let name) = token.kind {
          CSSWideKeyword(rawValue: name.lowercased()) != nil
        } else {
          false
        }
      }
    }
  }
}
