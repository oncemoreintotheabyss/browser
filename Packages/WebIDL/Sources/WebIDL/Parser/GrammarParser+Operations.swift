/// Operations, constructors and callback functions.
extension GrammarParser {
  /// https://webidl.spec.whatwg.org/#prod-RegularOperation
  /// and https://webidl.spec.whatwg.org/#prod-OperationRest
  mutating func parseRegularOperation(
    extendedAttributes: [IDLExtendedAttribute]
  ) throws(IDLSyntaxError) -> IDLOperation {
    let returnType = try parseType()
    let location = current.location
    let name = try parseOptionalOperationName()
    try expect("(")
    let arguments = try parseArgumentList()
    try expect(")")
    try expect(";")
    return IDLOperation(
      name: name,
      returnType: returnType,
      arguments: arguments,
      extendedAttributes: extendedAttributes,
      location: location
    )
  }

  /// https://webidl.spec.whatwg.org/#prod-SpecialOperation
  /// and https://webidl.spec.whatwg.org/#prod-Special
  mutating func parseSpecialOperation(
    extendedAttributes: [IDLExtendedAttribute]
  ) throws(IDLSyntaxError) -> IDLOperation {
    guard current.kind == .symbol, let special = IDLOperation.Special(rawValue: current.text)
    else { throw unexpected(expected: "'getter', 'setter' or 'deleter'") }
    advance()
    var operation = try parseRegularOperation(extendedAttributes: extendedAttributes)
    operation.special = special
    return operation
  }

  /// https://webidl.spec.whatwg.org/#prod-OptionalOperationName,
  /// https://webidl.spec.whatwg.org/#prod-OperationName
  /// and https://webidl.spec.whatwg.org/#prod-OperationNameKeyword
  private mutating func parseOptionalOperationName() throws(IDLSyntaxError) -> String? {
    if consume("includes") {
      return "includes"
    }
    guard current.kind == .identifier else { return nil }
    return try expectIdentifier()
  }

  /// https://webidl.spec.whatwg.org/#prod-Constructor
  mutating func parseConstructor(
    extendedAttributes: [IDLExtendedAttribute]
  ) throws(IDLSyntaxError) -> IDLConstructor {
    let location = try expect("constructor").location
    try expect("(")
    let arguments = try parseArgumentList()
    try expect(")")
    try expect(";")
    return IDLConstructor(
      arguments: arguments,
      extendedAttributes: extendedAttributes,
      location: location
    )
  }

  /// https://webidl.spec.whatwg.org/#prod-CallbackRest
  mutating func parseCallbackRest(
    extendedAttributes: [IDLExtendedAttribute]
  ) throws(IDLSyntaxError) -> IDLCallbackFunction {
    let location = current.location
    let name = try expectIdentifier()
    try expect("=")
    let returnType = try parseType()
    try expect("(")
    let arguments = try parseArgumentList()
    try expect(")")
    try expect(";")
    return IDLCallbackFunction(
      name: name,
      returnType: returnType,
      arguments: arguments,
      extendedAttributes: extendedAttributes,
      location: location
    )
  }

  /// https://webidl.spec.whatwg.org/#prod-Const
  /// and https://webidl.spec.whatwg.org/#prod-ConstType
  mutating func parseConst(
    extendedAttributes: [IDLExtendedAttribute]
  ) throws(IDLSyntaxError) -> IDLConstant {
    try expect("const")
    let type: IDLType
    if current.kind == .identifier {
      type = IDLType(.named(try expectIdentifier()))
    } else {
      type = IDLType(.primitive(try parsePrimitiveType()))
    }
    let location = current.location
    let name = try expectIdentifier()
    try expect("=")
    let value = try parseConstValue()
    try expect(";")
    return IDLConstant(
      name: name,
      type: type,
      value: value,
      extendedAttributes: extendedAttributes,
      location: location
    )
  }
}
