import JSBytecode
import JSHeap
import JSParser

/// The global `eval` function, called as a function: PerformEval with
/// `direct` false. Its argument runs as a Script in the global environment
/// of the realm, its lexical declarations in an environment of their own,
/// and its completion value is the result.
extension JSRuntime {
  /// eval ( x ).
  ///
  /// ECMA-262 section 19.2.1: <https://tc39.es/ecma262/#sec-eval-x>
  static func indirectEval(_ runtime: inout JSRuntime, _ call: HostCall) throws(JSThrow)
    -> JSValue
  {
    let argument = runtime.arguments(call).first ?? .undefined
    return try runtime.performIndirectEval(argument)
  }

  /// PerformEval ( x, strictCaller, direct ) with `direct` false: a value
  /// that is not a string is the result as it is.
  ///
  /// ECMA-262 section 19.2.1.1: <https://tc39.es/ecma262/#sec-performeval>
  mutating func performIndirectEval(_ argument: JSValue) throws(JSThrow) -> JSValue {
    guard let string = argument.string else { return argument }
    let source = heap.repairedSwiftString(of: string)
    let code = try Self.compileIndirectEval(source) { (kind, message) throws(JSThrow) in
      throw makeError(kind, message)
    }
    return try runNested(code, realm: currentRealmIndex)
  }

  /// Parses and compiles eval code. A syntax error is a SyntaxError; a
  /// construct the compiler does not support yet is an Error, so that it is
  /// never taken for one. ShadowRealm's evaluate compiles its code this way
  /// too.
  static func compileIndirectEval(
    _ source: String,
    _ fail: (ErrorKind, String) throws(JSThrow) -> Never
  ) throws(JSThrow) -> CodeBlock {
    let tree: JSSyntaxTree
    do {
      tree = try JSParser(source: source, sourceType: .script).parse()
    } catch {
      try fail(.syntaxError, error.message)
    }
    do {
      return try JSCompiler.compileIndirectEval(
        tree, analysis: JSScopeAnalysis(tree: tree), source: source)
    } catch {
      try fail(.error, "Not supported in eval code yet: \(error.message)")
    }
  }
}
