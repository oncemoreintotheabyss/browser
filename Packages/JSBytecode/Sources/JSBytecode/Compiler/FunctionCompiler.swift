import JSParser

/// Compiles one Script or function body to a `CodeBlock`. Nested functions
/// get compilers of their own.
struct FunctionCompiler {
  let unit: CompilationUnit
  var code: CodeBlock
  /// The scope the function's `this`, `arguments`, and `var` belong to.
  let functionScope: JSScopeID
  var isStrict: Bool
  /// The next free register; registers below it are in use.
  var nextRegister: UInt16
  /// The registers of the bindings placed in registers, in scopes open now.
  var bindingRegisters: [JSBindingID: Register] = [:]
  /// The environments this function has made and not yet left, innermost
  /// last.
  var openEnvironments: [OpenEnvironment] = []
  /// The scopes whose environments are on the callee's [[Environment]]
  /// chain, innermost first.
  let outerScopes: [JSScopeID]
  /// Where the function keeps its [[Environment]] when it needs it.
  var closureEnvironment = Register(0)
  var usesClosureEnvironment = false
  /// Statements that `break`, `continue`, and `return` leave or cross,
  /// innermost last.
  var controls: [ControlEntry] = []
  var constantIndices: [Constant: UInt32] = [:]
  var nameIndices: [[UInt16]: UInt32] = [:]
  /// The completion value of a Script, for an embedder that prints it.
  var completion: Register?
  /// Jumps to the end of the optional chain being compiled, innermost last.
  var chainExits: [[Int]] = []
  /// Labels written just before the statement being compiled.
  var pendingLabels: [JSNameID] = []
  /// Whether `this` starts uninitialized: a derived class's constructor,
  /// or an arrow function inside one.
  var isDerivedConstructor = false
  /// The register holding a generator function's generator object.
  var generatorRegister: Register?
  /// The register holding an async function's record, where its frame
  /// suspends and its promise is kept.
  var asyncRegister: Register?
  /// How many `try` blocks with a `catch` enclose the code being compiled:
  /// a call inside one is never in tail position.
  var catchingDepth = 0
  /// The registers holding the DisposeCapability of each statement list
  /// with `using` declarations being compiled, innermost last.
  var disposeCapabilities: [Register] = []
  /// Whether the code being compiled is the function's parameter list with
  /// defaults or patterns.
  var isCompilingParameters = false
  /// What a direct eval in this function's code may contain.
  var directEvalAllowances: DirectEvalAllowances = []

  init(
    unit: CompilationUnit,
    kind: FunctionKind,
    functionScope: JSScopeID,
    outerScopes: [JSScopeID],
    isStrict: Bool
  ) {
    self.unit = unit
    self.functionScope = functionScope
    self.outerScopes = outerScopes
    self.isStrict = isStrict
    code = CodeBlock(kind: kind)
    nextRegister = 2
    if isStrict { code.flags.insert(.strict) }
  }

  var tree: JSSyntaxTree { unit.tree }
  var analysis: JSScopeAnalysis { unit.analysis }

  func error(_ message: String, at node: JSNodeID) -> JSCompileError {
    JSCompileError(message: message, offset: Int(tree[node].range.start))
  }
}

/// An environment the function has made for a scope.
struct OpenEnvironment {
  var scope: JSScopeID
  var register: Register
}
