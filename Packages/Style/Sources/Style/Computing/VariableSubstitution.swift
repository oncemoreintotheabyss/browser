import CSSParser

/// `var()` substitution: CSS Variables 1, section 3.
///
/// "To substitute a var() in a property's value: If the custom property
/// named by the first argument to the var() function is animation-tainted
/// ... Otherwise, if the value of the custom property ... is anything but
/// the initial value, replace the var() function by the value of the
/// corresponding custom property. Otherwise, if the var() function has a
/// fallback value as its second argument, replace the var() function by the
/// fallback value. ... Otherwise, the property containing the var()
/// function is invalid at computed-value time."
enum VariableSubstitution {
  /// `values` with every `var()` replaced, or nil when one cannot be.
  static func substitute(
    _ values: [CSSComponentValue],
    lookup: (String) -> [CSSComponentValue]?
  ) -> [CSSComponentValue]? {
    var result: [CSSComponentValue] = []
    for value in values {
      switch value {
      case .function(var function):
        if function.name.lowercased() == "var" {
          guard let replacement = reference(function.value, lookup: lookup) else { return nil }
          result.append(contentsOf: replacement)
        } else {
          guard let inner = substitute(function.value, lookup: lookup) else { return nil }
          function.value = inner
          result.append(.function(function))
        }
      case .block(var block):
        guard let inner = substitute(block.value, lookup: lookup) else { return nil }
        block.value = inner
        result.append(.block(block))
      case .token:
        result.append(value)
      }
    }
    return result
  }

  /// "To replace a var() function": the first argument, itself with
  /// substitutions made, names a custom property; its value is the result,
  /// else the fallback after the first comma (which may be empty), else
  /// nil.
  private static func reference(
    _ arguments: [CSSComponentValue],
    lookup: (String) -> [CSSComponentValue]?
  ) -> [CSSComponentValue]? {
    let comma = arguments.firstIndex { $0.tokenKind == .comma }
    let first = Array(arguments[..<(comma ?? arguments.count)])
    if let substitutedName = substitute(first, lookup: lookup) {
      let name = substitutedName.filter { !$0.isWhitespace }
      if name.count == 1, case .identifier(let property) = name[0].tokenKind,
        property.hasPrefix("--"), let value = lookup(property)
      {
        return value
      }
    }
    guard let comma else { return nil }
    return substitute(unwrapped(Array(arguments[(comma + 1)...])), lookup: lookup)
  }

  /// A fallback that is one `{}`-block, with white space around it, stands for the block's
  /// contents (CSS Values 5, section 8.2: "{}-wrapped"), so that it can hold a top-level comma.
  private static func unwrapped(_ fallback: [CSSComponentValue]) -> [CSSComponentValue] {
    let values = fallback.filter { !$0.isWhitespace }
    guard values.count == 1, case .block(let block) = values[0], block.kind == .curlyBracket
    else { return fallback }
    return block.value
  }

  /// The custom properties of an element with `var()` resolved in their
  /// values. A property in a dependency cycle, or one referring to a
  /// property that does not exist without a fallback, is invalid at
  /// computed-value time and so has the initial value, which is the
  /// "guaranteed-invalid value" (section 2.2): it is left out.
  static func resolveCustomProperties(_ properties: [String: [CSSComponentValue]])
    -> [String: [CSSComponentValue]]
  {
    var resolved: [String: [CSSComponentValue]] = [:]
    var invalid = Set<String>()
    /// The properties being resolved, outermost first.
    var stack: [String] = []

    func resolve(_ name: String) -> [CSSComponentValue]? {
      if let value = resolved[name] { return value }
      if invalid.contains(name) { return nil }
      if let start = stack.firstIndex(of: name) {
        // A cycle makes every property in it invalid (section 2.3), and
        // only those: the ones that lead into it may still fall back.
        invalid.formUnion(stack[start...])
        return nil
      }
      guard let value = properties[name] else { return nil }
      guard DeclarationParser.containsVariableReference(value) else {
        resolved[name] = value
        return value
      }
      stack.append(name)
      let substituted = substitute(value, lookup: resolve)
      stack.removeLast()
      guard let substituted, !invalid.contains(name) else {
        invalid.insert(name)
        return nil
      }
      resolved[name] = substituted
      return substituted
    }

    for name in properties.keys.sorted() {
      _ = resolve(name)
    }
    return resolved
  }
}
