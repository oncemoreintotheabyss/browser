/// An expression of the part of JavaScript that web-platform-tests'
/// `css/selectors` pages use in their scripts. ``PageScriptParser`` makes
/// these, and ``PageScriptInterpreter`` runs them.
indirect enum PageScriptExpression {
  case array([PageScriptExpression])
  /// `name = value`.
  case assignment(String, PageScriptExpression)
  /// An operator between two operands: `+`, `-`, `<`, `===`, `&&`, ...
  case binary(String, PageScriptExpression, PageScriptExpression)
  case call(PageScriptExpression, [PageScriptExpression])
  /// `condition ? then : otherwise`.
  case conditional(PageScriptExpression, PageScriptExpression, PageScriptExpression)
  /// A function expression or an arrow function. An arrow function with an
  /// expression body has a body of one `return`.
  case function(parameters: [String], body: [PageScriptStatement])
  case index(PageScriptExpression, PageScriptExpression)
  case literal(PageScriptValue)
  case member(PageScriptExpression, String)
  case name(String)
  /// `{name: value, ...}`, with the properties in order.
  case object([(name: String, value: PageScriptExpression)])
  case template([PageScriptTemplatePart])
  /// `!`, `-`, or `typeof` before an operand.
  case unary(String, PageScriptExpression)
  /// `++name`, with how much it adds.
  case increment(String, amount: Double)
  case unsupported(String)
}

enum PageScriptTemplatePart {
  case text(String)
  case expression(PageScriptExpression)
}

indirect enum PageScriptStatement {
  case block([PageScriptStatement])
  /// `var`, `let`, or `const`, with or without a value.
  case declaration(String, PageScriptExpression?)
  case expression(PageScriptExpression)
  case forLoop(PageScriptForLoop)
  /// `for (const name of sequence) body`.
  case forOf(name: String, sequence: PageScriptExpression, body: PageScriptStatement)
  case function(name: String, parameters: [String], body: [PageScriptStatement])
  case ifElse(PageScriptExpression, PageScriptStatement, PageScriptStatement?)
  case returnValue(PageScriptExpression?)
  /// `try { body } catch (name) { handler }`.
  case tryCatch(body: [PageScriptStatement], name: String?, handler: [PageScriptStatement])
  case unsupported(String)
}

/// `for (initializer; condition; update) body`.
struct PageScriptForLoop {
  var initializer: PageScriptStatement?
  var condition: PageScriptExpression?
  var update: PageScriptExpression?
  var body: PageScriptStatement
}
