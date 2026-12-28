import JSBytecode
import JSHeap
import JSParser

/// Calls written `eval(...)`: a direct eval when the callee is %eval%.
extension JSRuntime {
  /// EvaluateCall for a call written `eval(...)`: if the callee is the
  /// realm's %eval%, PerformEval with `direct` true; otherwise an ordinary
  /// call, a tail call in tail position.
  ///
  /// ECMA-262 section 13.3.6.1: <https://tc39.es/ecma262/#sec-function-calls-runtime-semantics-evaluation>
  mutating func directEval(
    _ destination: Register,
    _ first: Register,
    _ count: Int,
    _ siteIndex: DirectEvalSiteIndex,
    _ state: inout ExecutionState
  ) throws(JSThrow) {
    let site = codes[state.codeID].block.directEvalSites[Int(siteIndex.index)]
    let base = state.base + Int(first.index)
    let eval = JSValue.object(realms[state.realm][.eval])
    guard heap.isStrictlyEqual(heap[register: base], eval) else {
      if site.isInTailPosition {
        try tailCall(destination, first, count, &state)
      } else {
        try call(destination, first, count, &state)
      }
      return
    }
    let argument = count > 0 ? heap[register: base + 2] : .undefined
    set(destination, state, try performDirectEval(argument, site: site, state))
  }

  /// The same for a call with spread arguments, which sit in an array in
  /// the first argument's register.
  mutating func directEvalWithSpread(
    _ destination: Register,
    _ first: Register,
    _ siteIndex: DirectEvalSiteIndex,
    _ state: inout ExecutionState
  ) throws(JSThrow) {
    let base = state.base + Int(first.index)
    let eval = JSValue.object(realms[state.realm][.eval])
    guard heap.isStrictlyEqual(heap[register: base], eval) else {
      try callWithSpread(destination, first, &state)
      return
    }
    let site = codes[state.codeID].block.directEvalSites[Int(siteIndex.index)]
    let argument = try arrayElements(heap[register: base + 2]).first ?? .undefined
    set(destination, state, try performDirectEval(argument, site: site, state))
  }

  /// PerformEval ( x, strictCaller, direct ) with `direct` true: the code
  /// runs as an arrow function made at the call would, with the caller's
  /// `this`, `new.target`, home object, and environment.
  ///
  /// ECMA-262 section 19.2.1.1: <https://tc39.es/ecma262/#sec-performeval>
  private mutating func performDirectEval(
    _ argument: JSValue,
    site: DirectEvalSite,
    _ state: ExecutionState
  ) throws(JSThrow) -> JSValue {
    guard let string = argument.string else { return argument }
    let code = try compileDirectEval(heap.codeUnits(of: string), site: site)
    let codeID = load(code, realm: UInt32(state.realm), referrer: codes[state.codeID].referrer)
    var slots = FunctionSlots(
      code: UInt32(codeID), realm: UInt32(state.realm),
      environment: value(site.environment, state), flags: [.strict, .lexicalThis])
    slots.lexicalThis = lexicalThis(forCode: codeID, state)
    slots.lexicalNewTarget = frames[frames.count - 1].newTarget
    if case .function(let caller) = heap.callableSlots(of: value(.callee, state)) {
      slots.homeObject = caller.homeObject
    }
    let function = heap.makeFunction(slots, prototype: realms[state.realm].functionPrototype)
    return try callCode(
      slots, callee: .object(function), this: value(.this, state), arguments: [],
      newTarget: .undefined)
  }

  /// Parses and compiles direct eval code, given as the string's code units
  /// so a lone surrogate in a literal stays one, against its site. A syntax
  /// error is a SyntaxError; a construct the compiler does not support yet
  /// is an Error, so that it is never taken for one.
  private mutating func compileDirectEval(
    _ codeUnits: ContiguousArray<UInt16>,
    site: DirectEvalSite
  ) throws(JSThrow) -> CodeBlock {
    let allowances = site.allowances
    let options = JSEvalOptions(
      isStrict: site.isStrict, allowsNewTarget: allowances.contains(.newTarget),
      allowsSuperProperty: allowances.contains(.superProperty),
      allowsSuperCall: allowances.contains(.superCall),
      forbidsArguments: allowances.contains(.forbidsArguments),
      privateNames: Self.privateNames(visibleAt: site))
    let tree: JSSyntaxTree
    do {
      tree = try JSParser(codeUnits: codeUnits, sourceType: .script, evalOptions: options).parse()
    } catch {
      throw makeError(.syntaxError, error.message)
    }
    // The source text of its functions: its UTF-8 has U+FFFD's three bytes
    // where the parser's offsets counted three for a lone surrogate.
    let source = String(decoding: codeUnits, as: UTF16.self)
    do {
      return try JSCompiler.compileDirectEval(
        tree, analysis: JSScopeAnalysis(tree: tree), source: source, site: site)
    } catch {
      if error.isSyntaxError { throw makeError(.syntaxError, error.message) }
      throw makeError(.error, "Not supported in eval code yet: \(error.message)")
    }
  }

  /// The private names of the classes around a direct eval, without their
  /// `#` (PerformEval's privateIdentifiers).
  private static func privateNames(visibleAt site: DirectEvalSite) -> Set<String> {
    var names: Set<String> = []
    for scope in site.scopes {
      for binding in scope.bindings where binding.kind == .privateName {
        names.insert(String(decoding: binding.name.dropFirst(), as: UTF16.self))
      }
    }
    return names
  }
}
