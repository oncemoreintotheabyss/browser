import JSBytecode
import JSHeap
import JSParser

/// The Function constructor: CreateDynamicFunction (ECMA-262 sections
/// 20.2.1.1 and 20.2.1.1.1) for normal functions, and for generators
/// through %GeneratorFunction%.
extension JSRuntime {
  /// Function ( ...parameterArgs, bodyArg ).
  ///
  /// ECMA-262 section 20.2.1.1: <https://tc39.es/ecma262/#sec-function-p1-p2-pn-body>
  static func functionConstructor(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let newTarget = call.newTarget.isUndefined ? call.callee : call.newTarget
    return try runtime.createDynamicFunction(
      runtime.arguments(call), prefix: "function", newTarget: newTarget)
  }

  /// CreateDynamicFunction ( constructor, newTarget, kind, parameterArgs,
  /// bodyArg ): the parameters and the body are each checked on their own
  /// (so neither can close the other early, or open a comment the other
  /// closes), then the whole source text is compiled as a parenthesized
  /// function expression in the global scope of the running realm.
  ///
  /// ECMA-262 section 20.2.1.1.1: <https://tc39.es/ecma262/#sec-createdynamicfunction>
  mutating func createDynamicFunction(
    _ arguments: [JSValue],
    prefix: String,
    newTarget: JSValue,
    fallbackPrototype: (Realm) -> JSObject = { $0.functionPrototype }
  ) throws(JSThrow) -> JSValue {
    var parameterTexts: [String] = []
    for argument in arguments.dropLast() {
      parameterTexts.append(heap.repairedSwiftString(of: try toString(argument)))
    }
    let body = try arguments.last.map { value throws(JSThrow) in
      heap.repairedSwiftString(of: try toString(value))
    }
    let parameters = parameterTexts.joined(separator: ",")
    let bodyText = "\n\(body ?? "")\n"
    guard Self.isOneFunctionExpression("(\(prefix) (\(parameters)\n) {})"),
      Self.isOneFunctionExpression("(\(prefix) () {\(bodyText)})")
    else {
      throw makeError(.syntaxError, "Invalid function parameters or body")
    }
    // Compiled without its name, which a function expression would bind
    // in its own scope; the name is set afterwards, as SetFunctionName does.
    var code: CodeBlock
    do {
      code = try Self.compile("(\(prefix) (\(parameters)\n) {\(bodyText)})")
    } catch {
      throw makeError(.syntaxError, "\(error)")
    }
    // Its [[SourceText]] is the text with the name, which was not compiled.
    let sourceText = Array("\(prefix) anonymous(\(parameters)\n) {\(bodyText)}".utf16)
    if !code.functions.isEmpty {
      code.functions[0].sourceText = SourceText(source: sourceText, range: 0..<sourceText.count)
    }
    let function = try runNested(code, realm: currentRealmIndex)
    guard let object = function.object else { return function }
    let scope = heap.openRootScope()
    defer { heap.closeRootScope(scope) }
    _ = heap.root(function)
    _ = try? heap.defineOwnProperty(
      object, keys.name,
      .data(
        .string(heap.makeString("anonymous")), writable: false, enumerable: false,
        configurable: true))
    let prototype = try self.prototype(from: newTarget, default: fallbackPrototype)
    _ = heap.setPrototypeOf(object, to: prototype)
    return function
  }

  /// Whether `source` parses as a Script that is exactly one parenthesized
  /// function expression.
  static func isOneFunctionExpression(_ source: String) -> Bool {
    guard let tree = try? JSParser(source: source, sourceType: .script).parse(),
      case .program(let body, _, _) = tree[tree.root].kind, body.count == 1,
      let statement = tree[body].first,
      case .expressionStatement(let expression, _) = tree[statement].kind,
      case .parenthesizedExpression(let inner) = tree[expression].kind,
      case .functionExpression = tree[inner].kind
    else { return false }
    return true
  }
}
