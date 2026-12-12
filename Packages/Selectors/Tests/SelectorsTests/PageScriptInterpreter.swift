import DOM

/// Runs the scripts of a web-platform-tests page against the page's tree,
/// knowing the part of JavaScript, the DOM, and testharness.js that the
/// `css/selectors` pages whose trees do not change use. See
/// ``PageScriptParser`` for the syntax, and `PageScriptInterpreter+DOM`
/// and `PageScriptInterpreter+Harness` for what is built in.
///
/// Each `test()` runs when it is called, as in testharness.js, and its
/// outcome is recorded under its name.
final class PageScriptInterpreter {
  let page: TestPage
  let global = PageScriptScope(parent: nil)

  /// Each subtest run, in order, with why it failed or `nil`.
  var results: [(name: String, failure: String?)] = []

  /// How many times one loop may go round, which stops a loop that would
  /// not end because something here differs from a browser.
  static let maximumIterations = 10_000

  init(page: TestPage) {
    self.page = page
  }

  /// Why each script that stopped early stopped.
  var scriptErrors: [String] = []

  /// Runs one script. An exception that reaches its top level stops it,
  /// as in a browser; the next script still runs.
  func run(_ script: String) {
    do {
      _ = try execute(PageScriptParser.statements(script), in: global)
    } catch {
      scriptErrors.append(String(describing: error))
    }
  }

  /// Runs statements, and returns the value of a `return` among them.
  func execute(_ statements: [PageScriptStatement], in scope: PageScriptScope) throws
    -> PageScriptValue?
  {
    for case .function(let name, let parameters, let body) in statements
    where !Self.protectedNames.contains(name) {
      scope.declare(name, .function(.closure(parameters: parameters, body: body, scope: scope)))
    }
    for statement in statements {
      if let value = try execute(statement, in: scope) {
        return value
      }
    }
    return nil
  }

  private func execute(_ statement: PageScriptStatement, in scope: PageScriptScope) throws
    -> PageScriptValue?
  {
    switch statement {
    case .block(let statements):
      return try execute(statements, in: PageScriptScope(parent: scope))
    case .declaration(let name, let value):
      scope.declare(name, try value.map { try evaluate($0, in: scope) } ?? .undefined)
    case .expression(let expression):
      _ = try evaluate(expression, in: scope)
    case .forLoop(let loop):
      return try execute(loop, in: PageScriptScope(parent: scope))
    case .forOf(let name, let sequence, let body):
      guard case .array(let elements) = try evaluate(sequence, in: scope) else {
        throw PageScriptError.unsupported("for...of over something other than an array")
      }
      for element in elements {
        let inner = PageScriptScope(parent: scope)
        inner.declare(name, element)
        if let value = try execute([body], in: inner) { return value }
      }
    case .function:
      break
    case .ifElse(let condition, let then, let otherwise):
      let branch = try evaluate(condition, in: scope).isTruthy ? then : otherwise
      return try branch.flatMap { try execute([$0], in: PageScriptScope(parent: scope)) }
    case .returnValue(let value):
      return try value.map { try evaluate($0, in: scope) } ?? .undefined
    case .tryCatch(let body, let name, let handler):
      return try execute(body: body, catching: name, handler: handler, in: scope)
    case .unsupported(let description):
      throw PageScriptError.unsupported(description)
    }
    return nil
  }

  private func execute(_ loop: PageScriptForLoop, in scope: PageScriptScope) throws
    -> PageScriptValue?
  {
    if let initializer = loop.initializer {
      _ = try execute([initializer], in: scope)
    }
    for _ in 0..<Self.maximumIterations {
      if let condition = loop.condition, !(try evaluate(condition, in: scope).isTruthy) {
        return nil
      }
      if let value = try execute([loop.body], in: PageScriptScope(parent: scope)) {
        return value
      }
      if let update = loop.update {
        _ = try evaluate(update, in: scope)
      }
    }
    throw PageScriptError.unsupported("a loop that does not end")
  }

  private func execute(
    body: [PageScriptStatement],
    catching name: String?,
    handler: [PageScriptStatement],
    in scope: PageScriptScope
  ) throws -> PageScriptValue? {
    let exception: PageScriptValue
    do {
      return try execute(body, in: PageScriptScope(parent: scope))
    } catch PageScriptError.thrown(let value) {
      exception = value
    } catch PageScriptError.assertion(let message) {
      exception = .string(message)
    }
    let inner = PageScriptScope(parent: scope)
    if let name {
      inner.declare(name, exception)
    }
    return try execute(handler, in: inner)
  }

  /// Calls a function with arguments.
  func call(_ function: PageScriptValue, _ arguments: [PageScriptValue]) throws -> PageScriptValue {
    switch function {
    case .function(.closure(let parameters, let body, let scope)):
      let inner = PageScriptScope(parent: scope)
      for (index, parameter) in parameters.enumerated() {
        inner.declare(parameter, index < arguments.count ? arguments[index] : .undefined)
      }
      return try execute(body, in: inner) ?? .undefined
    case .function(.builtIn(let name, let receiver)):
      return try callBuiltIn(name, receiver: receiver, arguments)
    default:
      throw PageScriptError.thrown(.string("TypeError: \(function.text) is not a function"))
    }
  }
}
