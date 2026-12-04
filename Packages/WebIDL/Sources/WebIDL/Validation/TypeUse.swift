/// A place where a type is written: the type of an attribute, argument, dictionary member and so
/// on, for the rules that check types.
struct TypeUse {
  enum Position: Equatable {
    case argument(isOptional: Bool)
    case attribute(isReadOnly: Bool, isStatic: Bool, onInterface: Bool)
    case callbackReturn
    case constant
    case declaration
    case dictionaryMember
    case operationReturn
    case typedef
  }

  var type: IDLType
  var position: Position

  /// A short description of the place, for messages, such as `attribute Node.parentNode`.
  var place: String

  var location: SourceLocation

  /// The extended attributes of the argument or dictionary member the type belongs to, which
  /// pass to the type when they are applicable to types and the argument is not optional or the
  /// member not required. https://webidl.spec.whatwg.org/#idl-annotated-types
  var passedExtendedAttributes: [IDLExtendedAttribute] = []

  /// The extended attributes associated with the type, its typedefs resolved.
  func associatedExtendedAttributes(in model: IDLModel) -> [IDLExtendedAttribute] {
    model.resolvingTypedefs(type).extendedAttributes
      + passedExtendedAttributes.filter {
        ExtendedAttributeDefinition.webIDL[$0.name]?.targets == [.type]
      }
  }
}

extension IDLModel {
  /// Every place a type is written in the model, in a stable order.
  func typeUses() -> [TypeUse] {
    var uses: [TypeUse] = []
    // A mixin's members are checked once, with the mixin, not with each interface including it.
    for declared in declaredMembers() {
      let onInterface = declared.owner == .interface || declared.owner == .interfaceMixin
      uses += Self.typeUses(of: declared.member, in: declared.ownerName, onInterface: onInterface)
    }
    for dictionary in dictionaries.values.sorted(by: { $0.name < $1.name }) {
      for member in dictionary.members {
        uses.append(
          TypeUse(
            type: member.type, position: .dictionaryMember,
            place: "dictionary member \(dictionary.name).\(member.name)", location: member.location,
            passedExtendedAttributes: member.isRequired ? [] : member.extendedAttributes))
      }
    }
    for callback in callbackFunctions.values.sorted(by: { $0.name < $1.name }) {
      uses.append(
        TypeUse(
          type: callback.returnType, position: .callbackReturn,
          place: "callback \(callback.name)", location: callback.location))
      uses += Self.typeUses(of: callback.arguments, in: "callback \(callback.name)")
    }
    for typedef in typedefs.values.sorted(by: { $0.name < $1.name }) {
      uses.append(
        TypeUse(
          type: typedef.type, position: .typedef, place: "typedef \(typedef.name)",
          location: typedef.location))
    }
    return uses
  }

  private static func typeUses(
    of member: IDLMember,
    in owner: String,
    onInterface: Bool
  ) -> [TypeUse] {
    let place = "\(owner).\(member.name ?? "")"
    switch member {
    case .asyncIterable(let declaration):
      return [declaration.keyType, declaration.valueType].compactMap { $0 }.map {
        TypeUse(type: $0, position: .declaration, place: owner, location: declaration.location)
      } + typeUses(of: declaration.arguments ?? [], in: owner)
    case .attribute(let attribute):
      let position = TypeUse.Position.attribute(
        isReadOnly: attribute.isReadOnly, isStatic: attribute.isStatic, onInterface: onInterface)
      return [
        TypeUse(
          type: attribute.type, position: position, place: "attribute \(place)",
          location: attribute.location)
      ]
    case .constant(let constant):
      return [
        TypeUse(
          type: constant.type, position: .constant, place: "constant \(place)",
          location: constant.location)
      ]
    case .constructor(let constructor):
      return typeUses(of: constructor.arguments, in: "constructor of \(owner)")
    case .iterable(let declaration):
      return [declaration.keyType, declaration.valueType].compactMap { $0 }.map {
        TypeUse(type: $0, position: .declaration, place: owner, location: declaration.location)
      }
    case .maplike(let declaration):
      return [declaration.keyType, declaration.valueType].map {
        TypeUse(type: $0, position: .declaration, place: owner, location: declaration.location)
      }
    case .operation(let operation):
      return [
        TypeUse(
          type: operation.returnType, position: .operationReturn, place: "operation \(place)",
          location: operation.location)
      ] + typeUses(of: operation.arguments, in: "operation \(place)")
    case .setlike(let declaration):
      return [
        TypeUse(
          type: declaration.valueType, position: .declaration, place: owner,
          location: declaration.location)
      ]
    case .stringifier:
      return []
    }
  }

  private static func typeUses(of arguments: [IDLArgument], in owner: String) -> [TypeUse] {
    arguments.map {
      TypeUse(
        type: $0.type, position: .argument(isOptional: $0.isOptional),
        place: "argument \($0.name) of \(owner)", location: $0.location,
        passedExtendedAttributes: $0.isOptional ? [] : $0.extendedAttributes)
    }
  }
}
