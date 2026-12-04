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
    declareGlobals()
    if !code.globals.isEmpty { emit(.declareGlobals) }
    try hoistFunctions(in: tree[body])
    for statement in tree[body] { try compileStatement(statement) }
    emit(.return(result))
    finishClosureEnvironment()
  }

  private mutating func declareGlobals() {
    for bindingID in analysis[analysis.rootScope].bindings {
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
