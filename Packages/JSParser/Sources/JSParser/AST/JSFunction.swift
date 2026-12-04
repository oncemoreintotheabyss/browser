/// The parts of a function: shared by declarations, expressions, arrow functions, and methods.
public struct JSFunction: Sendable, Hashable {
  /// The `identifier` naming the function, if it has one.
  public var name: JSNodeID?

  /// The parameters: binding patterns, `assignmentPattern`s for defaults, a final `restElement`.
  public var parameters: JSNodeList

  /// A `blockStatement`, or any expression when `flags` has `expressionBody`.
  public var body: JSNodeID

  /// What kind of function this is.
  public var flags: JSFunctionFlags

  /// Creates the parts of a function.
  public init(name: JSNodeID?, parameters: JSNodeList, body: JSNodeID, flags: JSFunctionFlags) {
    self.name = name
    self.parameters = parameters
    self.body = body
    self.flags = flags
  }
}

/// What kind of function a `JSFunction` is.
public struct JSFunctionFlags: OptionSet, Sendable, Hashable, CustomStringConvertible {
  public let rawValue: UInt8

  public init(rawValue: UInt8) {
    self.rawValue = rawValue
  }

  /// An async function, async generator, or async arrow function.
  public static let async = JSFunctionFlags(rawValue: 1 << 0)

  /// An arrow function whose body is an expression, not a block.
  public static let expressionBody = JSFunctionFlags(rawValue: 1 << 1)

  /// A generator or async generator.
  public static let generator = JSFunctionFlags(rawValue: 1 << 2)

  /// The parameters are plain identifiers: no defaults, patterns, or rest (IsSimpleParameterList).
  public static let simpleParameters = JSFunctionFlags(rawValue: 1 << 3)

  /// The function's code is strict mode code.
  public static let strict = JSFunctionFlags(rawValue: 1 << 4)

  public var description: String {
    var names: [String] = []
    if contains(.async) { names.append("async") }
    if contains(.expressionBody) { names.append("expressionBody") }
    if contains(.generator) { names.append("generator") }
    if contains(.simpleParameters) { names.append("simpleParameters") }
    if contains(.strict) { names.append("strict") }
    return "[" + names.joined(separator: ", ") + "]"
  }
}

/// The parts of a class: shared by declarations and expressions.
public struct JSClass: Sendable, Hashable {
  /// The `identifier` naming the class, if it has one.
  public var name: JSNodeID?

  /// The expression after `extends`, if there is one.
  public var superclass: JSNodeID?

  /// The elements: `methodDefinition`, `propertyDefinition`, and `staticBlock` nodes.
  public var body: JSNodeList

  /// Creates the parts of a class.
  public init(name: JSNodeID?, superclass: JSNodeID?, body: JSNodeList) {
    self.name = name
    self.superclass = superclass
    self.body = body
  }
}
