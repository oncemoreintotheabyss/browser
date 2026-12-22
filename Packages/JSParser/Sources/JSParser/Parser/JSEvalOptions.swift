/// How the source of a direct eval is parsed: a Script whose early errors
/// depend on where the eval is (PerformEval's strictCaller, inFunction,
/// inMethod, inDerivedConstructor, and inClassFieldInitializer).
///
/// ECMA-262 section 19.2.1.1: <https://tc39.es/ecma262/#sec-performeval>
public struct JSEvalOptions: Sendable, Hashable {
  /// The caller is strict mode code, so the eval code is too.
  public var isStrict: Bool
  /// `new.target` is allowed: the eval is inside a function.
  public var allowsNewTarget: Bool
  /// `super.name` is allowed: the eval is inside a method.
  public var allowsSuperProperty: Bool
  /// `super(...)` is allowed: the eval is inside a derived class's constructor.
  public var allowsSuperCall: Bool
  /// `arguments` is an early error: the eval is inside a class field initializer.
  public var forbidsArguments: Bool
  /// The private names the classes around the eval declare, without their
  /// `#`: eval code may use them (PerformEval's privateIdentifiers, which
  /// AllPrivateIdentifiersValid checks the code against).
  public var privateNames: Set<String>

  public init(
    isStrict: Bool = false,
    allowsNewTarget: Bool = false,
    allowsSuperProperty: Bool = false,
    allowsSuperCall: Bool = false,
    forbidsArguments: Bool = false,
    privateNames: Set<String> = []
  ) {
    self.isStrict = isStrict
    self.allowsNewTarget = allowsNewTarget
    self.allowsSuperProperty = allowsSuperProperty
    self.allowsSuperCall = allowsSuperCall
    self.forbidsArguments = forbidsArguments
    self.privateNames = privateNames
  }

  /// The parser's context at the start of the eval code.
  var context: JSParserContext {
    var context: JSParserContext = []
    if isStrict { context.insert(.strict) }
    if allowsNewTarget { context.insert(.newTarget) }
    if allowsSuperProperty { context.insert(.superProperty) }
    if allowsSuperCall { context.insert(.superCall) }
    if forbidsArguments { context.insert(.forbidArguments) }
    return context
  }
}
