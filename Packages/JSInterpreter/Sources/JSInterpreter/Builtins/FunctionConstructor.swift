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
    // Code units, not Swift strings, so a lone surrogate stays one.
    var parameterTexts: [[UInt16]] = []
    for argument in arguments.dropLast() {
      parameterTexts.append(Array(heap.codeUnits(of: try toString(argument))))
    }
    let body = try arguments.last.map { value throws(JSThrow) in
      Array(heap.codeUnits(of: try toString(value)))
    }
    let parameters = Array(parameterTexts.joined(separator: [UInt16](",".utf16)))
    let bodyText = Self.utf16("\n") + (body ?? []) + Self.utf16("\n")
    let prefixText = Self.utf16(prefix)
    let parametersEnd = Self.utf16("\n) {")
    guard
      Self.isOneFunctionExpression(
        Self.utf16("(") + prefixText + Self.utf16(" (") + parameters + parametersEnd
          + Self.utf16("})")),
      Self.isOneFunctionExpression(
        Self.utf16("(") + prefixText + Self.utf16(" () {") + bodyText + Self.utf16("})"))
    else {
      throw makeError(.syntaxError, "Invalid function parameters or body")
    }
    // Compiled without its name, which a function expression would bind
    // in its own scope; the name is set afterwards, as SetFunctionName does.
    var code: CodeBlock
    do {
      code = try Self.compileDynamicFunction(
        Self.utf16("(") + prefixText + Self.utf16(" (") + parameters + parametersEnd + bodyText
          + Self.utf16("})"))
    } catch {
      throw makeError(.syntaxError, "\(error)")
    }
    // Its [[SourceText]] is the text with the name, which was not compiled.
    let sourceText =
      prefixText + Self.utf16(" anonymous(") + parameters + parametersEnd + bodyText
      + Self.utf16("}")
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

  private static func utf16(_ text: String) -> [UInt16] { Array(text.utf16) }

  /// Parses and compiles a dynamic function's source, given as code units,
  /// as a Script.
  private static func compileDynamicFunction(_ codeUnits: [UInt16])
    throws(JSEvaluationError) -> CodeBlock
  {
    let tree: JSSyntaxTree
    do {
      tree = try JSParser(codeUnits: codeUnits, sourceType: .script).parse()
    } catch {
      throw .syntax(error.message)
    }
    // The source text of its functions: its UTF-8 has U+FFFD's three bytes
    // where the parser's offsets counted three for a lone surrogate.
    let source = String(decoding: codeUnits, as: UTF16.self)
    do {
      return try JSCompiler.compileScript(
        tree, analysis: JSScopeAnalysis(tree: tree), source: source)
    } catch {
      throw .unsupported(error.message)
    }
  }

  /// Whether `source` parses as a Script that is exactly one parenthesized
  /// function expression.
  static func isOneFunctionExpression(_ source: [UInt16]) -> Bool {
    guard let tree = try? JSParser(codeUnits: source, sourceType: .script).parse(),
      case .program(let body, _, _) = tree[tree.root].kind, body.count == 1,
      let statement = tree[body].first,
      case .expressionStatement(let expression, _) = tree[statement].kind,
      case .parenthesizedExpression(let inner) = tree[expression].kind,
      case .functionExpression = tree[inner].kind
    else { return false }
    return true
  }
}
