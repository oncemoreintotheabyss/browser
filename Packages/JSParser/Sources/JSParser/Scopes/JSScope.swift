/// The index of a scope in `JSScopeAnalysis.scopes`.
public struct JSScopeID: Sendable, Hashable {
  /// The position of the scope in `JSScopeAnalysis.scopes`.
  public let index: UInt32

  /// Creates the identifier of the scope at `index`.
  public init(index: UInt32) {
    self.index = index
  }
}

/// A region of source text in which names are declared: one environment of the specification.
public struct JSScope: Sendable, Hashable {
  /// What opens the scope.
  public var kind: JSScopeKind

  /// The node that opens the scope. See `JSScopeKind` for which node each kind is opened by.
  public var node: JSNodeID

  /// The scope this one is inside, or nil for the `script` or `module` scope.
  public var parent: JSScopeID?

  /// The nearest scope, this one included, whose kind `isFunctionBoundary`. `this`, `arguments`,
  /// `new.target`, and `super` belong to it, and a binding referenced from a different one is
  /// captured.
  public var functionScope: JSScopeID

  /// The names declared in this scope, in the order they were first declared.
  public var bindings: [JSBindingID] = []

  /// Facts about the scope. Facts about a function's code are set on its `functionScope`.
  public var flags: JSScopeFlags

  /// Creates a scope.
  public init(
    kind: JSScopeKind, node: JSNodeID, parent: JSScopeID?, functionScope: JSScopeID,
    flags: JSScopeFlags
  ) {
    self.kind = kind
    self.node = node
    self.parent = parent
    self.functionScope = functionScope
    self.flags = flags
  }
}

/// What opens a scope, and so which node a `JSScope` is opened by.
public enum JSScopeKind: String, Sendable, CaseIterable {
  /// A `blockStatement`, a `switchStatement` (its cases, not its discriminant), a `forStatement`,
  /// `forInStatement`, or `forOfStatement` whose head declares `let`, `const`, `using`, or
  /// `await using`, or a `functionDeclaration` that is the whole body of an `if` or `else`
  /// (Annex B.3.3, which treats it as if it were in a block).
  case block

  /// A `catchClause`: its parameter. Its body is a `block` scope of its own.
  case catchClause

  /// A `classDeclaration` or `classExpression`: the class's own name, its private names, its
  /// heritage, and its computed keys.
  case `class`

  /// A `propertyDefinition` with an initializer. The initializer is evaluated like a method body.
  case classField

  /// A function of any kind: its parameters, the implicit `arguments`, and, unless the parameters
  /// contain expressions, everything its body declares. Opened by the function node.
  case function

  /// The body of a function whose parameters contain expressions (a default value or a computed
  /// key), which the specification evaluates in an environment of their own. Opened by the body.
  case functionBody

  /// A named `functionExpression`: the name, which only the function itself sees. Opened by the
  /// function node, just outside its `function` scope.
  case functionName

  /// The top of a Module. Opened by the `program`.
  case module

  /// The top of a Script. Opened by the `program`.
  case script

  /// A class `staticBlock`.
  case staticBlock

  /// The body of a `withStatement`: an object environment, which declares nothing the parser can
  /// see.
  case with

  /// Whether `this`, `arguments`, and `var` stop here: a function, class field, static block, or
  /// the top of a Script or Module.
  public var isFunctionBoundary: Bool {
    switch self {
    case .classField, .function, .module, .script, .staticBlock: true
    case .block, .catchClause, .class, .functionBody, .functionName, .with: false
    }
  }
}

/// Facts about a scope.
public struct JSScopeFlags: OptionSet, Sendable, Hashable, CustomStringConvertible {
  public let rawValue: UInt16

  public init(rawValue: UInt16) {
    self.rawValue = rawValue
  }

  /// The scope's code is strict mode code.
  public static let strict = JSScopeFlags(rawValue: 1 << 0)

  /// An arrow function's `function` scope.
  public static let arrow = JSScopeFlags(rawValue: 1 << 1)

  /// A `function` scope whose parameters contain an expression, so its body has a `functionBody`
  /// scope of its own (ContainsExpression of the formal parameters).
  public static let parameterExpressions = JSScopeFlags(rawValue: 1 << 2)

  /// A function boundary whose code, or an arrow function's inside it, calls `eval` directly. The
  /// evaluated code may use every name in scope there, and `this`, `arguments`, `new.target`, and
  /// `super`.
  public static let directEval = JSScopeFlags(rawValue: 1 << 3)

  /// A scope that `var` stops at, in sloppy mode code that calls `eval` directly, so the evaluated
  /// code may declare new names in it. A name not found in or below it cannot be resolved
  /// statically.
  public static let sloppyDirectEval = JSScopeFlags(rawValue: 1 << 4)

  /// A function boundary whose code, or an arrow function's inside it, uses `this`.
  public static let usesThis = JSScopeFlags(rawValue: 1 << 5)

  /// A function boundary whose code, or an arrow function's inside it, uses `super.name` or
  /// `super[name]`.
  public static let usesSuperProperty = JSScopeFlags(rawValue: 1 << 6)

  /// A function boundary whose code, or an arrow function's inside it, calls `super(...)`.
  public static let usesSuperCall = JSScopeFlags(rawValue: 1 << 7)

  /// A function boundary whose code, or an arrow function's inside it, uses `new.target`.
  public static let usesNewTarget = JSScopeFlags(rawValue: 1 << 8)

  /// A `function` scope that must create an arguments object: it has a binding named `arguments`
  /// that the arguments object initializes (FunctionDeclarationInstantiation's
  /// argumentsObjectNeeded), and that binding is used or visible to a direct `eval`.
  public static let needsArgumentsObject = JSScopeFlags(rawValue: 1 << 9)

  public var description: String {
    var names: [String] = []
    if contains(.strict) { names.append("strict") }
    if contains(.arrow) { names.append("arrow") }
    if contains(.parameterExpressions) { names.append("parameterExpressions") }
    if contains(.directEval) { names.append("directEval") }
    if contains(.sloppyDirectEval) { names.append("sloppyDirectEval") }
    if contains(.usesThis) { names.append("usesThis") }
    if contains(.usesSuperProperty) { names.append("usesSuperProperty") }
    if contains(.usesSuperCall) { names.append("usesSuperCall") }
    if contains(.usesNewTarget) { names.append("usesNewTarget") }
    if contains(.needsArgumentsObject) { names.append("needsArgumentsObject") }
    return "[" + names.joined(separator: ", ") + "]"
  }
}
