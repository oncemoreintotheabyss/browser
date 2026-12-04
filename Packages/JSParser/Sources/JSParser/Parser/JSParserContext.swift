/// What the grammar allows at the parser's current position: the specification's grammar parameters
/// (`[Yield]`, `[Await]`, `[Return]`, `[In]`) and the facts its early errors ask about.
struct JSParserContext: OptionSet {
  let rawValue: UInt16

  /// `await` starts an AwaitExpression: inside an async function, or at the top of a Module.
  static let await = JSParserContext(rawValue: 1 << 0)

  /// `in` is not a binary operator here: the first clause of a `for` statement.
  static let disallowIn = JSParserContext(rawValue: 1 << 1)

  /// `arguments` may not be referenced: a class field initializer or a class static block.
  static let forbidArguments = JSParserContext(rawValue: 1 << 2)

  /// `new.target` is allowed: inside a function that is not an arrow function at the top level.
  static let newTarget = JSParserContext(rawValue: 1 << 3)

  /// Inside formal parameters, where `yield` and `await` expressions are early errors.
  static let parameters = JSParserContext(rawValue: 1 << 4)

  /// `return` is allowed: inside a function body.
  static let `return` = JSParserContext(rawValue: 1 << 5)

  /// Inside a class static block, where `await` is reserved. Functions inside it, arrow functions
  /// included, start afresh.
  static let staticBlock = JSParserContext(rawValue: 1 << 6)

  /// Strict mode code.
  static let strict = JSParserContext(rawValue: 1 << 7)

  /// `super(...)` is allowed: the constructor of a derived class.
  static let superCall = JSParserContext(rawValue: 1 << 8)

  /// `super.name` is allowed: a method, accessor, field initializer, or static block.
  static let superProperty = JSParserContext(rawValue: 1 << 9)

  /// `yield` starts a YieldExpression: inside a generator.
  static let yield = JSParserContext(rawValue: 1 << 10)

  /// What an arrow function keeps from the code around it.
  static let inheritedByArrowFunctions: JSParserContext = [
    .forbidArguments, .newTarget, .strict, .superCall, .superProperty,
  ]
}

/// Errors that depend on what an expression turns out to be, kept until the parser knows.
///
/// `{ a = 1 }` is an error as an object literal and fine as a pattern; `[...a,]` is the reverse.
struct JSCoverState {
  /// Where the expression is invalid unless it is reinterpreted as a pattern.
  var expressionErrorOffset: Int?

  /// Where the expression is invalid if it is reinterpreted as a pattern.
  var patternErrorOffset: Int?

  /// Both states' errors, keeping the earlier offset of each kind.
  func merged(with other: JSCoverState) -> JSCoverState {
    JSCoverState(
      expressionErrorOffset: Self.earlier(expressionErrorOffset, other.expressionErrorOffset),
      patternErrorOffset: Self.earlier(patternErrorOffset, other.patternErrorOffset)
    )
  }

  private static func earlier(_ first: Int?, _ second: Int?) -> Int? {
    guard let first else { return second }
    guard let second else { return first }
    return min(first, second)
  }
}
