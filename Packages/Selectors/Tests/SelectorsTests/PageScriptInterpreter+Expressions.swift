extension PageScriptInterpreter {
  func evaluate(_ expression: PageScriptExpression, in scope: PageScriptScope) throws
    -> PageScriptValue
  {
    switch expression {
    case .array(let elements):
      return .array(try elements.map { try evaluate($0, in: scope) })
    case .assignment(let name, let value):
      let result = try evaluate(value, in: scope)
      guard scope.assign(name, result) else {
        throw PageScriptError.unsupported("assigning to the undeclared \(name)")
      }
      return result
    case .binary(let symbol, let left, let right):
      return try binary(symbol, left, right, in: scope)
    case .call(let callee, let arguments):
      let function = try evaluate(callee, in: scope)
      return try call(function, try arguments.map { try evaluate($0, in: scope) })
    case .conditional(let condition, let then, let otherwise):
      let branch = try evaluate(condition, in: scope).isTruthy ? then : otherwise
      return try evaluate(branch, in: scope)
    case .function(let parameters, let body):
      return .function(.closure(parameters: parameters, body: body, scope: scope))
    case .increment(let name, let amount):
      guard case .number(let number)? = scope.lookUp(name) else {
        throw PageScriptError.unsupported("incrementing \(name)")
      }
      _ = scope.assign(name, .number(number + amount))
      return .number(number + amount)
    case .index(let object, let index):
      return try element(of: evaluate(object, in: scope), at: evaluate(index, in: scope))
    case .literal(let value):
      return value
    case .member(let object, let name):
      return try property(name, of: evaluate(object, in: scope))
    case .name(let name):
      return try value(named: name, in: scope)
    case .object(let properties):
      var object: [String: PageScriptValue] = [:]
      for property in properties {
        object[property.name] = try evaluate(property.value, in: scope)
      }
      return .object(object)
    case .template(let parts):
      return .string(try parts.map { try text(of: $0, in: scope) }.joined())
    case .unary(let symbol, let operand):
      return try unary(symbol, operand, in: scope)
    case .unsupported(let description):
      throw PageScriptError.unsupported(description)
    }
  }

  private func text(of part: PageScriptTemplatePart, in scope: PageScriptScope) throws -> String {
    switch part {
    case .text(let text): text
    case .expression(let expression): try evaluate(expression, in: scope).text
    }
  }

  /// A variable, or else a global: a built-in, or an element by its ID,
  /// as the window's named properties give.
  private func value(named name: String, in scope: PageScriptScope) throws -> PageScriptValue {
    if let value = scope.lookUp(name) ?? globalValue(name) {
      return value
    }
    if let element = page.tree.element(withID: name, in: page.document) {
      return .node(element)
    }
    throw PageScriptError.thrown(.string("ReferenceError: \(name) is not defined"))
  }

  private func unary(_ symbol: String, _ operand: PageScriptExpression, in scope: PageScriptScope)
    throws -> PageScriptValue
  {
    switch symbol {
    case "!":
      return .boolean(!(try evaluate(operand, in: scope).isTruthy))
    case "-":
      guard case .number(let number) = try evaluate(operand, in: scope) else {
        throw PageScriptError.unsupported("negating something other than a number")
      }
      return .number(-number)
    default:
      // `typeof` of an undeclared name is "undefined", not an exception.
      let value = try? evaluate(operand, in: scope)
      return .string(value?.typeName ?? "undefined")
    }
  }

  private func binary(
    _ symbol: String,
    _ left: PageScriptExpression,
    _ right: PageScriptExpression,
    in scope: PageScriptScope
  ) throws -> PageScriptValue {
    let leftValue = try evaluate(left, in: scope)
    switch symbol {
    case "&&": return leftValue.isTruthy ? try evaluate(right, in: scope) : leftValue
    case "||": return leftValue.isTruthy ? leftValue : try evaluate(right, in: scope)
    default: break
    }
    let rightValue = try evaluate(right, in: scope)
    switch (symbol, leftValue, rightValue) {
    case ("===", _, _): return .boolean(leftValue.isStrictlyEqual(to: rightValue))
    case ("!==", _, _): return .boolean(!leftValue.isStrictlyEqual(to: rightValue))
    case ("==", _, _): return .boolean(leftValue.isLooselyEqual(to: rightValue))
    case ("!=", _, _): return .boolean(!leftValue.isLooselyEqual(to: rightValue))
    case ("+", .number(let first), .number(let second)): return .number(first + second)
    case ("+", _, _): return .string(leftValue.text + rightValue.text)
    case ("-", .number(let first), .number(let second)): return .number(first - second)
    case ("<", .number(let first), .number(let second)): return .boolean(first < second)
    case (">", .number(let first), .number(let second)): return .boolean(first > second)
    case ("<=", .number(let first), .number(let second)): return .boolean(first <= second)
    case (">=", .number(let first), .number(let second)): return .boolean(first >= second)
    default: throw PageScriptError.unsupported("\(symbol) on \(leftValue.typeName)")
    }
  }

  private func element(of object: PageScriptValue, at index: PageScriptValue) throws
    -> PageScriptValue
  {
    switch (object, index) {
    case (.array(let elements), .number(let number)):
      let position = number.isFinite ? Int(number) : -1
      return elements.indices.contains(position) ? elements[position] : .undefined
    case (_, .string(let name)):
      return try property(name, of: object)
    default:
      throw PageScriptError.unsupported("indexing \(object.typeName)")
    }
  }
}
