import JSParser

/// Compiles a parsed Script, with its scope analysis, to bytecode.
public enum JSCompiler {
  /// Compiles a Script. `source` is the text it was parsed from, for the
  /// line table.
  public static func compileScript(
    _ tree: JSSyntaxTree,
    analysis: JSScopeAnalysis,
    source: String
  ) throws(JSCompileError) -> CodeBlock {
    guard case .program(let body, let sourceType, let isStrict) = tree[tree.root].kind else {
      throw JSCompileError(message: "Not a program", offset: 0)
    }
    if sourceType == .module {
      throw JSCompileError(message: "Modules are not supported yet", offset: 0)
    }
    let unit = CompilationUnit(tree: tree, analysis: analysis, source: source)
    var compiler = FunctionCompiler(
      unit: unit, kind: .script, functionScope: analysis.rootScope, outerScopes: [],
      isStrict: isStrict)
    try compiler.compileScriptBody(body)
    return compiler.code
  }

  /// Compiles a Module that imports and exports nothing. It runs once, as an
  /// async function would: strict, with `this` undefined, its top-level
  /// bindings in its own environment rather than the global one, and
  /// top-level `await`. Running it returns a promise that settles when its
  /// body finishes, which a module without `await` has done by then.
  /// Import and export declarations are not supported yet.
  ///
  /// ECMA-262 section 16.2.1.6.5: <https://tc39.es/ecma262/#sec-source-text-module-record-execute-module>
  public static func compileModule(
    _ tree: JSSyntaxTree,
    analysis: JSScopeAnalysis,
    source: String
  ) throws(JSCompileError) -> CodeBlock {
    guard case .program(let body, .module, _) = tree[tree.root].kind else {
      throw JSCompileError(message: "Not a module", offset: 0)
    }
    for item in tree[body] where isModuleDeclaration(tree[item].kind) {
      throw JSCompileError(
        message: "Imports and exports are not supported yet", offset: Int(tree[item].range.start))
    }
    let unit = CompilationUnit(tree: tree, analysis: analysis, source: source)
    var compiler = FunctionCompiler(
      unit: unit, kind: .script, functionScope: analysis.rootScope, outerScopes: [],
      isStrict: true)
    compiler.code.flags.insert(.async)
    try compiler.compileModuleBody(body)
    return compiler.code
  }

  private static func isModuleDeclaration(_ kind: JSNodeKind) -> Bool {
    switch kind {
    case .exportAllDeclaration, .exportDeclaration, .exportDefaultDeclaration,
      .exportNamedDeclaration, .importDeclaration:
      true
    default: false
    }
  }

  /// Compiles a Script parsed from indirect eval's argument: PerformEval
  /// with `direct` false. It runs like a Script, with the global object as
  /// `this`, but its lexical declarations (and in strict mode all of them)
  /// are its own, and its sloppy mode `var` and function declarations are
  /// deletable global bindings (`GlobalDeclarations.isEval`).
  ///
  /// ECMA-262 section 19.2.1.1: <https://tc39.es/ecma262/#sec-performeval>
  public static func compileIndirectEval(
    _ tree: JSSyntaxTree,
    analysis: JSScopeAnalysis,
    source: String
  ) throws(JSCompileError) -> CodeBlock {
    guard case .program(let body, .script, let isStrict) = tree[tree.root].kind else {
      throw JSCompileError(message: "Not a script", offset: 0)
    }
    let unit = CompilationUnit(tree: tree, analysis: analysis, source: source, isEval: true)
    var compiler = FunctionCompiler(
      unit: unit, kind: .script, functionScope: analysis.rootScope, outerScopes: [],
      isStrict: isStrict)
    compiler.code.globals.isEval = true
    try compiler.compileScriptBody(body)
    return compiler.code
  }

  /// Compiles a Script parsed from a direct eval's argument: PerformEval
  /// with `direct` true, at `site`. It runs as an arrow function made at the
  /// call would, with the caller's `this` and the environment in the
  /// site's register as its [[Environment]]; names its own scopes do not
  /// declare are looked for in the site's scopes, then globally. It is
  /// strict if it says so or its caller is.
  ///
  /// Sloppy mode `var` and function declarations are global bindings when
  /// the caller's variable environment is global; in a function they are
  /// the caller's binding of the name, or a property of the eval variables
  /// object in its variable environment.
  ///
  /// ECMA-262 section 19.2.1.1: <https://tc39.es/ecma262/#sec-performeval>
  public static func compileDirectEval(
    _ tree: JSSyntaxTree,
    analysis: JSScopeAnalysis,
    source: String,
    site: DirectEvalSite
  ) throws(JSCompileError) -> CodeBlock {
    guard case .program(let body, .script, let isStrict) = tree[tree.root].kind else {
      throw JSCompileError(message: "Not a script", offset: 0)
    }
    let unit = CompilationUnit(tree: tree, analysis: analysis, source: source, directEvalSite: site)
    let strict = isStrict || site.isStrict
    if !strict { try checkEvalDeclarations(unit, site: site) }
    var compiler = FunctionCompiler(
      unit: unit, kind: .script, functionScope: analysis.rootScope, outerScopes: [],
      isStrict: strict)
    compiler.directEvalAllowances = site.allowances
    compiler.code.globals.isEval = true
    try compiler.compileScriptBody(body)
    return compiler.code
  }

  /// Parses and compiles the source text of a Script: the usual way in.
  public static func compileScript(source: String) throws -> CodeBlock {
    let tree = try JSParser(source: source, sourceType: .script).parse()
    return try compileScript(tree, analysis: JSScopeAnalysis(tree: tree), source: source)
  }
}

extension FunctionCompiler {
  /// A Script: GlobalDeclarationInstantiation, the functions it declares,
  /// then its statements, keeping the value of the last expression
  /// statement as the completion value.
  mutating func compileScriptBody(_ body: JSNodeList) throws(JSCompileError) {
    code.flags.insert(.usesThis)
    closureEnvironment = allocate()
    emit(.nop)
    let result = allocate()
    completion = result
    emit(.loadUndefined(result))
    // Eval code's own bindings; a Script's are all global, so it enters none.
    let mark = enterScopes(openedBy: tree.root)
    for binding in analysis[analysis.rootScope].bindings
    where analysis[binding].kind == .var && unit.placement(of: binding) != .global {
      try initializeToUndefined(binding, at: tree.root)
    }
    declareGlobals()
    if !code.globals.isEmpty { emit(.declareGlobals) }
    declareCallerVariables()
    try hoistFunctions(in: tree[body])
    for statement in tree[body] { try compileStatement(statement) }
    emit(.return(result))
    leaveScopes(mark)
    finishClosureEnvironment()
  }

  /// A Module's body: InitializeEnvironment's bindings in the module's own
  /// environment, then the statements, inside an async function's start
  /// and end, so that its promise is fulfilled with undefined when the body
  /// finishes and rejected with what it throws.
  mutating func compileModuleBody(_ body: JSNodeList) throws(JSCompileError) {
    closureEnvironment = allocate()
    emit(.nop)
    let asyncStart = startAsyncFunction()
    let mark = enterScopes(openedBy: tree.root)
    for binding in analysis[analysis.rootScope].bindings where analysis[binding].kind == .var {
      try initializeToUndefined(binding, at: tree.root)
    }
    try hoistFunctions(in: tree[body])
    for statement in tree[body] { try compileStatement(statement) }
    let result = allocate()
    emit(.loadUndefined(result))
    emitFunctionReturn(result)
    leaveScopes(mark)
    finishAsyncFunction(from: asyncStart)
    finishClosureEnvironment()
  }

  private mutating func declareGlobals() {
    for bindingID in analysis[analysis.rootScope].bindings
    where unit.placement(of: bindingID) == .global {
      let binding = analysis[bindingID]
      let bindingName = name(binding.name)
      switch binding.kind {
      case .function: code.globals.functions.append(bindingName)
      case .var: code.globals.variables.append(bindingName)
      case .let, .class:
        code.globals.lexicals.append(LexicalDeclaration(name: bindingName, isConstant: false))
      case .const:
        code.globals.lexicals.append(LexicalDeclaration(name: bindingName, isConstant: true))
      default: break
      }
    }
  }
}
