/// Whether a default value suits the type of its optional argument or dictionary member.
///
/// https://webidl.spec.whatwg.org/#dfn-optional-argument-default-value and
/// https://webidl.spec.whatwg.org/#dfn-dictionary-member-default-value
struct DefaultValueCompatibility {
  let model: IDLModel

  /// Why `value` cannot be the default of a member of type `type`, or `nil` when it can.
  func problem(with value: IDLDefaultValue, for type: IDLType) -> String? {
    let resolved = model.resolvingTypedefs(type)
    // A union's default initializes one of its members; nullability allows null.
    let candidates =
      resolved.flattenedMemberTypes.isEmpty ? [resolved] : resolved.flattenedMemberTypes
    switch value {
    case .null:
      return resolved.includesNullableType || resolved.kind == .any
        ? nil : "null needs a nullable type"
    case .undefined:
      return resolved.kind == .any || candidates.contains { $0.kind == .undefined }
        ? nil : "undefined needs the type any or a union with undefined"
    case .emptySequence:
      return candidates.contains(where: Self.isSequence) ? nil : "[] needs a sequence type"
    case .emptyDictionary:
      return candidates.contains(where: isDictionary) ? nil : "{} needs a dictionary type"
    case .string(let string):
      return stringProblem(string, candidates: candidates)
    case .constant(let constant):
      return candidates.contains { Self.accepts(constant, $0) } || resolved.kind == .any
        ? nil : "\(constant) does not suit the type"
    }
  }

  private func stringProblem(_ string: String, candidates: [IDLType]) -> String? {
    for candidate in candidates {
      switch candidate.kind {
      case .string, .any: return nil
      case .named(let name):
        guard let enumeration = model.enumerations[name] else { continue }
        // "its default value if specified must be one of the enumeration's values."
        return enumeration.values.contains(string)
          ? nil : "\"\(string)\" is not a value of the enumeration \(name)"
      default: continue
      }
    }
    return "a string needs a string or enumeration type"
  }

  /// Whether a constant value can be a value of `type`: "the type of an integer token is the
  /// same as the type of the constant, dictionary member or optional argument it is being used
  /// as the value of", and its value "must not lie outside the valid range of values for its
  /// type"; a decimal is a `float` or a `double`. https://webidl.spec.whatwg.org/#idl-constants
  static func accepts(_ constant: IDLConstantValue, _ type: IDLType) -> Bool {
    guard case .primitive(let primitive) = type.kind else { return false }
    switch constant {
    case .boolean: return primitive == .boolean
    case .decimal: return primitive.isNumeric && !primitive.isInteger
    case .integer:
      guard primitive.isNumeric || primitive == .bigint, let value = constant.integerValue else {
        return false
      }
      return primitive.contains(value)
    // "Infinity, -Infinity and NaN must not be used as the value of a float or double."
    case .infinity, .notANumber:
      return primitive == .unrestrictedDouble || primitive == .unrestrictedFloat
    }
  }

  private static func isSequence(_ type: IDLType) -> Bool {
    if case .sequence = type.kind {
      return true
    }
    return false
  }

  private func isDictionary(_ type: IDLType) -> Bool {
    Distinguishability(model: model).isDictionary(type)
  }
}
