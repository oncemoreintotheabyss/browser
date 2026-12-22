/// What a call `eval(...)` that may be a direct eval can see where it is
/// written: PerformEval's strictCaller, and the environment its eval code
/// runs in, with the names each environment on that chain holds. Eval code
/// compiled against a site reaches the caller's bindings through their
/// slots, and the names no scope holds in the global environment.
///
/// ECMA-262 section 13.3.6.1: <https://tc39.es/ecma262/#sec-function-calls-runtime-semantics-evaluation>
public struct DirectEvalSite: Hashable, Sendable {
  /// Whether the caller is strict mode code.
  public var isStrict: Bool
  /// The register holding the innermost environment at the call: the eval
  /// code's [[Environment]]. Undefined in it means no environment.
  public var environment: Register
  /// The scopes of the environments on that chain, innermost first: the
  /// first is the environment in `environment`, the next its parent.
  public var scopes: [DirectEvalScope]
  /// Whether the call is in tail position in strict code, so that, when the
  /// callee is not %eval%, it is a `tailCall`.
  public var isInTailPosition = false

  public init(isStrict: Bool, environment: Register, scopes: [DirectEvalScope]) {
    self.isStrict = isStrict
    self.environment = environment
    self.scopes = scopes
  }
}

/// One environment on a direct eval site's chain.
public struct DirectEvalScope: Hashable, Sendable {
  /// Whether it is a `with` statement's, whose one slot holds its object:
  /// a name may be a property of the object.
  public var isWith: Bool
  public var bindings: [DirectEvalBinding]

  public init(isWith: Bool, bindings: [DirectEvalBinding]) {
    self.isWith = isWith
    self.bindings = bindings
  }
}

/// A binding a direct eval's code may use, in a slot of its scope's
/// environment.
public struct DirectEvalBinding: Hashable, Sendable {
  /// The name, as UTF-16 code units.
  public var name: [UInt16]
  public var slot: UInt16
  public var kind: DirectEvalBindingKind

  public init(name: [UInt16], slot: UInt16, kind: DirectEvalBindingKind) {
    self.name = name
    self.slot = slot
    self.kind = kind
  }
}

/// How eval code may use a binding of its caller.
public enum DirectEvalBindingKind: String, Hashable, Sendable {
  /// A `var`, a parameter, a function, or `arguments`: always initialized.
  case variable
  /// A `let` or a `class`: checked for its temporal dead zone.
  case lexical
  /// A `const` or a class's own name: checked, and never assigned.
  case constant
  /// A named function expression's own name: assigning it does nothing in
  /// sloppy mode code and throws in strict mode code.
  case functionName
}
