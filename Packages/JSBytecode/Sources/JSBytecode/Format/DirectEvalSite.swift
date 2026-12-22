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
  /// Whether the call is in a function's parameter list, where eval code
  /// may not declare `arguments`.
  public var isInParameters = false
  /// Whether the caller's variable environment is the global environment:
  /// sloppy mode eval code's `var` and function declarations are then
  /// global bindings, as indirect eval's are.
  public var declaresVariablesGlobally: Bool
  /// What the caller's function lets eval code use (PerformEval's
  /// inFunction, inMethod, inDerivedConstructor, and
  /// inClassFieldInitializer).
  public var allowances: DirectEvalAllowances

  public init(
    isStrict: Bool,
    environment: Register,
    scopes: [DirectEvalScope],
    declaresVariablesGlobally: Bool = false,
    allowances: DirectEvalAllowances = []
  ) {
    self.isStrict = isStrict
    self.environment = environment
    self.scopes = scopes
    self.declaresVariablesGlobally = declaresVariablesGlobally
    self.allowances = allowances
  }
}

/// What eval code may contain, from the function a direct eval is in (an
/// arrow function's are its enclosing function's).
///
/// ECMA-262 section 19.2.1.1: <https://tc39.es/ecma262/#sec-performeval>
public struct DirectEvalAllowances: OptionSet, Hashable, Sendable {
  public let rawValue: UInt8

  public init(rawValue: UInt8) {
    self.rawValue = rawValue
  }

  /// `new.target`: inside a function.
  public static let newTarget = Self(rawValue: 1 << 0)
  /// `super.name`: inside a method, or a class field initializer.
  public static let superProperty = Self(rawValue: 1 << 1)
  /// `super(...)`: inside a derived class's constructor.
  public static let superCall = Self(rawValue: 1 << 2)
  /// `arguments` is an early error: inside a class field initializer.
  public static let forbidsArguments = Self(rawValue: 1 << 3)
}

/// One environment on a direct eval site's chain.
public struct DirectEvalScope: Hashable, Sendable {
  /// Whether it is a `with` statement's, whose one slot holds its object:
  /// a name may be a property of the object.
  public var isWith: Bool
  public var bindings: [DirectEvalBinding]
  /// For the variable environment of a function with a sloppy direct eval,
  /// the slot holding the object of the `var`s and functions eval code
  /// declared there (`evalVariables`), which a name is looked for in when
  /// no binding of the scope has it.
  public var evalVariablesSlot: UInt16?

  public init(isWith: Bool, bindings: [DirectEvalBinding], evalVariablesSlot: UInt16? = nil) {
    self.isWith = isWith
    self.bindings = bindings
    self.evalVariablesSlot = evalVariablesSlot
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
  /// A parameter: checked, since one of a list with defaults is in its
  /// temporal dead zone until its element runs, but eval code may declare
  /// a `var` of its name.
  case parameter
  /// A `const` or a class's own name: checked, and never assigned.
  case constant
  /// A named function expression's own name: assigning it does nothing in
  /// sloppy mode code and throws in strict mode code.
  case functionName
  /// A class's private name, listed with its `#`: eval code reaches it
  /// only through `a.#x` and `#x in a`, and it is never assigned.
  case privateName
}
