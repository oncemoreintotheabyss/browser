/// The index of a binding in `JSScopeAnalysis.bindings`.
public struct JSBindingID: Sendable, Hashable {
  /// The position of the binding in `JSScopeAnalysis.bindings`.
  public let index: UInt32

  /// Creates the identifier of the binding at `index`.
  public init(index: UInt32) {
    self.index = index
  }
}

/// A name declared in a scope.
///
/// A name declared more than once in the same scope (`var a; var a;`, or a function and a `var` of
/// the same name) is one binding.
public struct JSBinding: Sendable, Hashable {
  /// The name. For a `privateName` binding, the name without the `#`.
  public var name: JSNameID

  /// How the name was declared. When a name is declared more than once, the first declaration's
  /// kind, except that a function declaration wins over `var` and a parameter, and `arguments`
  /// wins over `var`.
  public var kind: JSBindingKind

  /// The scope that declares it.
  public var scope: JSScopeID

  /// The `identifier` or `privateName` of the first declaration, or nil for a binding no source
  /// text declares: the implicit `arguments`, or the `var` that Annex B adds for a function
  /// declared in a block.
  public var node: JSNodeID?

  /// For a function declared in a block in sloppy mode code, the binding in the enclosing function
  /// or Script that Annex B.3.2 also assigns it to when the declaration is evaluated.
  public var annexBVariable: JSBindingID?

  /// How the binding is used.
  public var flags: JSBindingFlags = []

  /// Creates a binding.
  public init(name: JSNameID, kind: JSBindingKind, scope: JSScopeID, node: JSNodeID?) {
    self.name = name
    self.kind = kind
    self.scope = scope
    self.node = node
  }
}

/// How a name was declared.
public enum JSBindingKind: String, Sendable, CaseIterable {
  /// The binding the arguments object initializes: implicit, or a `var arguments` in a function
  /// that also gets the arguments object.
  case arguments
  case awaitUsing = "await using"
  case catchParameter
  /// The binding a class declaration makes in the enclosing scope.
  case `class`
  /// The binding a named class makes inside its own `class` scope. It is immutable.
  case className
  case const
  case function
  /// The binding a named function expression makes in its own `functionName` scope. Assigning to
  /// it does nothing in sloppy mode and throws in strict mode.
  case functionName
  case `import`
  case `let`
  case parameter
  /// A private name declared by a class element: a field, method, or accessor.
  case privateName
  case using
  case `var`

  /// Whether the binding is in its temporal dead zone until its declaration is evaluated.
  public var isLexical: Bool {
    switch self {
    case .awaitUsing, .class, .className, .const, .let, .using: true
    case .arguments, .catchParameter, .function, .functionName, .import, .parameter, .privateName,
      .var:
      false
    }
  }
}

/// How a binding is used.
public struct JSBindingFlags: OptionSet, Sendable, Hashable, CustomStringConvertible {
  public let rawValue: UInt8

  public init(rawValue: UInt8) {
    self.rawValue = rawValue
  }

  /// A reference reads it.
  public static let read = JSBindingFlags(rawValue: 1 << 0)

  /// A reference assigns to it. A `var` initializer counts, since it is an assignment by name (it
  /// may even assign to a `catch` parameter); `let`, `const`, and parameter initialization do not.
  public static let written = JSBindingFlags(rawValue: 1 << 1)

  /// It must outlive its scope's activation or be reachable by name: a reference from a different
  /// function boundary uses it, or a direct `eval` in its scope or inside it can.
  public static let captured = JSBindingFlags(rawValue: 1 << 2)

  public var description: String {
    var names: [String] = []
    if contains(.read) { names.append("read") }
    if contains(.written) { names.append("written") }
    if contains(.captured) { names.append("captured") }
    return "[" + names.joined(separator: ", ") + "]"
  }
}
