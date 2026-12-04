import JSLexer

/// Assignment targets, and expressions reinterpreted as patterns: the left of `=`, the head of
/// `for-in` and `for-of`, and arrow function parameters. The nodes are rewritten in place.
extension JSParser {
  /// Makes the left-hand side of `=` an assignment target: a pattern if it is an array or object
  /// literal, otherwise a simple target.
  mutating func reinterpretAsAssignmentTarget(_ nodeID: JSNodeID) throws(JSSyntaxError) {
    switch kind(of: nodeID) {
    case .arrayExpression, .objectExpression:
      if let offset = cover.patternErrorOffset {
        throw syntaxError("A rest element must be last", at: offset)
      }
      try reinterpretAsPattern(nodeID, isBinding: false)
    default:
      try checkSimpleAssignmentTarget(nodeID, allowsCalls: true)
    }
  }

  /// Makes the expressions on `scratch` from `mark` the parameters of an arrow function.
  mutating func reinterpretAsArrowParameters(from mark: Int) throws(JSSyntaxError) {
    for index in mark..<scratch.count {
      let parameter = scratch[index]
      if case .spreadElement(let argument) = kind(of: parameter) {
        try reinterpretAsRest(parameter, argument: argument, isBinding: true)
        if index != scratch.count - 1 {
          throw syntaxError("A rest parameter must be last", at: start(of: parameter))
        }
      } else {
        try reinterpretAsPattern(parameter, isBinding: true)
      }
    }
  }

  /// - Parameter allowsCalls: whether a call is accepted in sloppy mode, to fail when it runs. The
  ///   specification lets web browsers do so ("web-compat" AssignmentTargetType) for `=`, the
  ///   arithmetic assignment operators, `++`, `--`, and the head of `for-in` and `for-of`.
  /// - Throws: unless `nodeID` is a simple assignment target: a name or a property access.
  func checkSimpleAssignmentTarget(
    _ nodeID: JSNodeID, allowsCalls: Bool = false
  ) throws(JSSyntaxError) {
    switch kind(of: nodeID) {
    case .identifier(let name):
      try checkBindingName(name, at: start(of: nodeID))
    case .memberExpression:
      break
    case .callExpression where allowsCalls && !isStrict:
      break
    case .parenthesizedExpression(let expression):
      try checkSimpleAssignmentTarget(expression, allowsCalls: allowsCalls)
    default:
      throw syntaxError("Invalid assignment target", at: start(of: nodeID))
    }
  }

  /// Rewrites an expression as the pattern it covers, or checks a node that is a pattern already.
  ///
  /// - Parameter isBinding: whether the pattern declares names (parameters) or assigns to targets.
  mutating func reinterpretAsPattern(
    _ nodeID: JSNodeID, isBinding: Bool
  ) throws(JSSyntaxError) {
    switch kind(of: nodeID) {
    case .identifier(let name):
      try checkBindingName(name, at: start(of: nodeID))
    case .elision:
      break
    case .memberExpression where !isBinding:
      break
    case .parenthesizedExpression(let expression) where !isBinding:
      try checkParenthesizedTarget(expression)
    case .arrayExpression(let elements), .arrayPattern(let elements):
      try reinterpretAsArrayElements(elements, isBinding: isBinding)
      tree.replaceKind(of: nodeID, with: .arrayPattern(elements: elements))
    case .objectExpression(let properties), .objectPattern(let properties):
      try reinterpretAsObjectProperties(properties, isBinding: isBinding)
      tree.replaceKind(of: nodeID, with: .objectPattern(properties: properties))
    case .assignmentExpression(.assign, let left, let right),
      .assignmentPattern(let left, let right):
      try reinterpretAsPattern(left, isBinding: isBinding)
      tree.replaceKind(of: nodeID, with: .assignmentPattern(left: left, right: right))
    case .restElement(let argument):
      try reinterpretAsRest(nodeID, argument: argument, isBinding: isBinding)
    default:
      throw syntaxError("Invalid destructuring target", at: start(of: nodeID))
    }
  }

  /// Inside a pattern, parentheses may only be around a simple target: `[(a)] = b`.
  private func checkParenthesizedTarget(_ nodeID: JSNodeID) throws(JSSyntaxError) {
    switch kind(of: nodeID) {
    case .identifier, .memberExpression, .parenthesizedExpression:
      try checkSimpleAssignmentTarget(nodeID)
    default:
      throw syntaxError("Invalid destructuring target", at: start(of: nodeID))
    }
  }

  private mutating func reinterpretAsArrayElements(
    _ elements: JSNodeList, isBinding: Bool
  ) throws(JSSyntaxError) {
    let last = Int(elements.start) + Int(elements.count) - 1
    for index in tree[elements].indices {
      let element = tree.listItems[index]
      switch kind(of: element) {
      case .restElement(let argument), .spreadElement(let argument):
        if index != last {
          throw syntaxError("A rest element must be last", at: start(of: element))
        }
        try reinterpretAsRest(element, argument: argument, isBinding: isBinding)
      default:
        try reinterpretAsPattern(element, isBinding: isBinding)
      }
    }
  }

  private mutating func reinterpretAsObjectProperties(
    _ properties: JSNodeList, isBinding: Bool
  ) throws(JSSyntaxError) {
    let last = Int(properties.start) + Int(properties.count) - 1
    for index in tree[properties].indices {
      let property = tree.listItems[index]
      switch kind(of: property) {
      case .property(_, let value, .initializer, let flags) where !flags.contains(.method):
        try reinterpretAsPattern(value, isBinding: isBinding)
      case .restElement(let argument), .spreadElement(let argument):
        if index != last {
          throw syntaxError("A rest element must be last", at: start(of: property))
        }
        try checkObjectRestTarget(argument, isBinding: isBinding)
        tree.replaceKind(of: property, with: .restElement(argument: argument))
      default:
        throw syntaxError("Invalid destructuring target", at: start(of: property))
      }
    }
  }

  /// The target of `...rest` in an object pattern: a name, or when assigning a simple target.
  private func checkObjectRestTarget(_ nodeID: JSNodeID, isBinding: Bool) throws(JSSyntaxError) {
    if isBinding, identifierName(of: nodeID) == nil {
      throw syntaxError("Invalid rest element", at: start(of: nodeID))
    }
    try checkSimpleAssignmentTarget(nodeID)
  }

  /// `...target` in an array pattern or a parameter list: any pattern, without a default.
  private mutating func reinterpretAsRest(
    _ nodeID: JSNodeID, argument: JSNodeID, isBinding: Bool
  ) throws(JSSyntaxError) {
    switch kind(of: argument) {
    case .assignmentExpression, .assignmentPattern:
      throw syntaxError("A rest element cannot have a default", at: start(of: argument))
    default:
      try reinterpretAsPattern(argument, isBinding: isBinding)
    }
    tree.replaceKind(of: nodeID, with: .restElement(argument: argument))
  }
}
