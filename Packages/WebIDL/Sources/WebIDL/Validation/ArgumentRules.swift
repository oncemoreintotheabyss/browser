/// The rules on the arguments of operations, constructors and callback functions.
/// https://webidl.spec.whatwg.org/#idl-operations
struct ArgumentRules: ValidationRule {
  func diagnostics(in model: IDLModel) -> [IDLDiagnostic] {
    var found: [IDLDiagnostic] = []
    let compatibility = DefaultValueCompatibility(model: model)
    for declared in model.declaredMembers() {
      let arguments: [IDLArgument]
      switch declared.member {
      case .constructor(let constructor): arguments = constructor.arguments
      case .operation(let operation): arguments = operation.arguments
      default: continue
      }
      found += Self.variadicProblems(arguments)
      found += Self.dictionaryArgumentProblems(arguments, model: model)
      found += Self.defaultValueProblems(arguments, compatibility)
    }
    for callback in model.callbackFunctions.values.sorted(by: { $0.name < $1.name }) {
      found += Self.variadicProblems(callback.arguments)
      found += Self.defaultValueProblems(callback.arguments, compatibility)
    }
    return found
  }

  /// "An argument must not be declared with the ... token unless it is the final argument in
  /// the operation's argument list."
  private static func variadicProblems(_ arguments: [IDLArgument]) -> [IDLDiagnostic] {
    arguments.dropLast().filter(\.isVariadic).map {
      .error(
        "variadic-not-last", "the variadic argument \($0.name) is not the last", at: $0.location)
    }
  }

  /// "If the type of an argument is a dictionary type or a union type that has a dictionary type
  /// as one of its flattened member types, and that dictionary type and its ancestors have no
  /// required members, and the argument is either the final argument or is followed only by
  /// optional arguments, then the argument must be specified as optional and have a default
  /// value provided."
  private static func dictionaryArgumentProblems(
    _ arguments: [IDLArgument],
    model: IDLModel
  ) -> [IDLDiagnostic] {
    var found: [IDLDiagnostic] = []
    for (index, argument) in arguments.enumerated() {
      let isFollowedOnlyByOptionals = arguments[(index + 1)...].allSatisfy(\.isOptional)
      guard isFollowedOnlyByOptionals, !argument.isVariadic,
        hasDictionaryWithoutRequiredMembers(argument.type, model: model)
      else { continue }
      if !argument.isOptional || argument.defaultValue == nil {
        found.append(
          .error(
            "dictionary-argument-optional",
            "the argument \(argument.name) takes a dictionary with no required members, "
              + "so it must be optional with a default value",
            at: argument.location))
      }
    }
    return found
  }

  private static func hasDictionaryWithoutRequiredMembers(_ type: IDLType, model: IDLModel) -> Bool
  {
    let resolved = model.resolvingTypedefs(type)
    let candidates =
      resolved.flattenedMemberTypes.isEmpty ? [resolved] : resolved.flattenedMemberTypes
    return candidates.contains { candidate in
      guard case .named(let name) = candidate.kind, let dictionary = model.dictionaries[name] else {
        return false
      }
      return !model.inheritanceChain(of: dictionary).contains {
        $0.members.contains(where: \.isRequired)
      }
    }
  }

  private static func defaultValueProblems(
    _ arguments: [IDLArgument],
    _ compatibility: DefaultValueCompatibility
  ) -> [IDLDiagnostic] {
    arguments.compactMap { argument in
      guard let value = argument.defaultValue,
        let problem = compatibility.problem(with: value, for: argument.type)
      else { return nil }
      return .error(
        "invalid-default-value", "the default value of \(argument.name): \(problem)",
        at: argument.location)
    }
  }
}
