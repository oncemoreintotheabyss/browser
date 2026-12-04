/// An extended attribute where it was written.
struct ExtendedAttributeOccurrence {
  var attribute: IDLExtendedAttribute
  var target: ExtendedAttributeTarget

  /// For an argument or a dictionary member: whether the extended attributes that are
  /// applicable to types pass through to its type. They do for an argument not declared
  /// optional and a dictionary member not declared required.
  /// https://webidl.spec.whatwg.org/#idl-annotated-types
  var passesToType = false
}

extension IDLModel {
  /// Every extended attribute in the model, once each, with what it was written on.
  func extendedAttributeOccurrences() -> [ExtendedAttributeOccurrence] {
    var found: [ExtendedAttributeOccurrence] = []
    func add(_ attributes: [IDLExtendedAttribute], _ target: ExtendedAttributeTarget) {
      found += attributes.map { ExtendedAttributeOccurrence(attribute: $0, target: target) }
    }
    for interface in sortedInterfaces {
      add(interface.extendedAttributes, .interface)
      add(interface.partials.flatMap(\.extendedAttributes), .partialInterface)
    }
    for mixin in interfaceMixins.values.sorted(by: { $0.name < $1.name }) {
      add(mixin.extendedAttributes, .interfaceMixin)
      add(mixin.partials.flatMap(\.extendedAttributes), .partialInterfaceMixin)
    }
    for namespace in namespaces.values.sorted(by: { $0.name < $1.name }) {
      add(namespace.extendedAttributes, .namespace)
      add(namespace.partials.flatMap(\.extendedAttributes), .partialNamespace)
    }
    add(callbackInterfaces.values.flatMap(\.extendedAttributes), .callbackInterface)
    add(enumerations.values.flatMap(\.extendedAttributes), .enumeration)
    add(typedefs.values.flatMap(\.extendedAttributes), .typedef)
    for callback in callbackFunctions.values {
      add(callback.extendedAttributes, .callbackFunction)
      found += Self.occurrences(in: callback.arguments)
    }
    for dictionary in sortedDictionaries {
      add(dictionary.extendedAttributes, .dictionary)
      for member in dictionary.members {
        found += member.extendedAttributes.map {
          ExtendedAttributeOccurrence(
            attribute: $0, target: .dictionaryMember, passesToType: !member.isRequired)
        }
      }
    }
    for declared in declaredMembers() {
      found += Self.occurrences(in: declared.member)
    }
    for use in typeUses() {
      for type in use.type.selfAndNestedTypes {
        add(type.extendedAttributes, .type)
      }
    }
    return found
  }

  private static func occurrences(in member: IDLMember) -> [ExtendedAttributeOccurrence] {
    let target: ExtendedAttributeTarget
    var arguments: [IDLArgument] = []
    switch member {
    case .asyncIterable(let declaration):
      target = .declaration
      arguments = declaration.arguments ?? []
    case .attribute: target = .attribute
    case .constant: target = .constant
    case .constructor(let constructor):
      target = .constructor
      arguments = constructor.arguments
    case .iterable, .maplike, .setlike: target = .declaration
    case .operation(let operation):
      target = .operation
      arguments = operation.arguments
    case .stringifier: target = .stringifier
    }
    return member.extendedAttributes.map {
      ExtendedAttributeOccurrence(attribute: $0, target: target)
    }
      + occurrences(in: arguments)
  }

  private static func occurrences(in arguments: [IDLArgument]) -> [ExtendedAttributeOccurrence] {
    arguments.flatMap { argument in
      argument.extendedAttributes.map {
        ExtendedAttributeOccurrence(
          attribute: $0, target: .argument, passesToType: !argument.isOptional)
      }
    }
  }
}
