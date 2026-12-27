import JSParser

/// Where a binding lives at run time, decided once for the whole tree.
enum BindingPlacement: Hashable {
  /// A register of the frame of the function whose scope declares it.
  case register
  /// A slot of the environment its scope makes.
  case slot(UInt16)
  /// A property of the global object or a binding of the global lexical
  /// environment, found by name: everything a Script declares at its top.
  case global
  /// A named function expression's own name, read from the callee register.
  case callee
  /// A sloppy direct eval's `var` or function declared in its caller's
  /// variable environment inside a function, found by name: the caller's
  /// binding of that name, or the property eval code added to the
  /// environment's eval variables object.
  case callerVariable
}

/// What the compiler knows about the whole tree before compiling any of it:
/// where each binding lives, which scopes need an environment, and which
/// references need a temporal dead zone check.
struct CompilationUnit {
  let tree: JSSyntaxTree
  let analysis: JSScopeAnalysis
  let lines: SourceLines
  /// The source's UTF-16 code units, which every function's source text
  /// shares.
  let sourceCodeUnits: [UInt16]
  /// The range of each function whose source text is not its own node's:
  /// a method's is its MethodDefinition, and a class constructor's the
  /// whole class.
  var sourceRanges: [JSNodeID: JSSourceRange] = [:]
  var placements: [BindingPlacement]
  /// The number of slots of each scope's environment; zero for a scope that
  /// needs none.
  var slotCounts: [Int]
  /// References to lexical bindings that may run before the binding is
  /// initialized.
  var checkedReferences: Set<JSNodeID> = []
  /// Bindings with at least one checked reference.
  var checkedBindings: Set<JSBindingID> = []
  /// The function declaration each function's name identifier belongs to.
  var functionDeclarations: [JSNodeID: JSNodeID] = [:]
  /// Where the declaration of each lexically declared identifier ends: its
  /// binding is initialized there.
  var declarationEnds: [JSNodeID: UInt32] = [:]
  /// The start offsets of every assignment and update, sorted.
  var assignmentStarts: [UInt32] = []
  /// For the variable scope of a function with a sloppy direct eval, the
  /// slot of its environment that holds the object of the `var`s and
  /// functions eval code declares there.
  var evalVariablesSlots: [JSScopeID: UInt16] = [:]
  /// The module environment's slot for `*default*`, the binding of a
  /// default export with no name of its own.
  var defaultExportSlot: UInt16?

  /// Whether the tree is indirect eval code: its top-level lexical
  /// declarations, and in strict mode all of them, are its own, not global.
  let isEval: Bool
  /// For direct eval code, what its caller can see: names no scope of the
  /// tree declares are looked for there before the global environment.
  let directEvalSite: DirectEvalSite?

  init(
    tree: JSSyntaxTree,
    analysis: JSScopeAnalysis,
    source: String,
    isEval: Bool = false,
    directEvalSite: DirectEvalSite? = nil
  ) {
    self.tree = tree
    self.analysis = analysis
    self.isEval = isEval || directEvalSite != nil
    self.directEvalSite = directEvalSite
    lines = SourceLines(source)
    sourceCodeUnits = Array(source.utf16)
    placements = Array(repeating: .register, count: analysis.bindings.count)
    slotCounts = Array(repeating: 0, count: analysis.scopes.count)
    indexNodes()
    indexSourceRanges()
    placeBindings()
    findCheckedReferences()
  }

  func placement(of binding: JSBindingID) -> BindingPlacement {
    placements[Int(binding.index)]
  }

  func slotCount(of scope: JSScopeID) -> Int {
    slotCounts[Int(scope.index)]
  }

  /// Whether any assignment or update starts inside the range: whether
  /// evaluating that source may change a variable kept in a register.
  func containsAssignment(_ range: JSSourceRange) -> Bool {
    var low = 0
    var high = assignmentStarts.count
    while low < high {
      let middle = (low + high) / 2
      if assignmentStarts[middle] < range.start { low = middle + 1 } else { high = middle }
    }
    return low < assignmentStarts.count && assignmentStarts[low] < range.end
  }

  private mutating func indexNodes() {
    for (index, node) in tree.nodes.enumerated() {
      let nodeID = JSNodeID(index: UInt32(index))
      switch node.kind {
      case .assignmentExpression, .updateExpression: assignmentStarts.append(node.range.start)
      case .functionDeclaration(let function):
        if let name = function.name { functionDeclarations[name] = nodeID }
      case .variableDeclaration(let kind, let declarations) where kind.isLexical:
        for declarator in tree[declarations] {
          guard case .variableDeclarator(let target, _) = tree[declarator].kind else { continue }
          markDeclared(target, end: tree[declarator].range.end)
        }
      case .classDeclaration(let parts):
        if let name = parts.name { declarationEnds[name] = node.range.end }
      case .forInStatement(let left, let right, _), .forOfStatement(let left, let right, _, _):
        markForHead(left, end: tree[right].range.end)
      default: break
      }
    }
    assignmentStarts.sort()
  }

  /// The binding of a `for (let x of y)` head is in its temporal dead zone
  /// while `y` is evaluated.
  private mutating func markForHead(_ left: JSNodeID, end: UInt32) {
    guard case .variableDeclaration(let kind, let declarations) = tree[left].kind, kind.isLexical
    else { return }
    for declarator in tree[declarations] {
      guard case .variableDeclarator(let target, _) = tree[declarator].kind else { continue }
      markDeclared(target, end: end)
    }
  }

  private mutating func markDeclared(_ pattern: JSNodeID, end: UInt32) {
    for identifier in PatternNames.identifiers(in: pattern, tree: tree) {
      declarationEnds[identifier] = end
    }
  }
}
