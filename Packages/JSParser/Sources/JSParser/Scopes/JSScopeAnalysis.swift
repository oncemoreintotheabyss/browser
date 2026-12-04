/// The scopes of a parsed Script or Module, the names each declares, and what each reference
/// resolves to: what the compiler needs to place variables and resolve names.
///
/// It is a side table to the `JSSyntaxTree` it was made from, keyed by `JSNodeID`, and like the tree
/// it is plain data.
public struct JSScopeAnalysis: Sendable, Hashable {
  /// Every scope. A scope comes after its parent; the first is the `script` or `module` scope.
  public internal(set) var scopes: [JSScope] = []

  /// Every binding.
  public internal(set) var bindings: [JSBinding] = []

  /// Every reference, in the order the walk met them: source order, except that a class's elements
  /// come after its heritage.
  public internal(set) var references: [JSReference] = []

  /// The first scope each node opens. A node opens at most a few, one after another.
  var firstScopeByNode: [JSNodeID: JSScopeID] = [:]

  /// The binding each declaring `identifier` or `privateName` names.
  var bindingByNode: [JSNodeID: JSBindingID] = [:]

  /// The position in `references` of each referencing node.
  var referenceIndexByNode: [JSNodeID: Int] = [:]

  /// Analyzes `tree`, which must have come from `JSParser.parse()`.
  public init(tree: JSSyntaxTree) {
    var analyzer = JSScopeAnalyzer(tree: tree)
    analyzer.analyze()
    self = analyzer.analysis
  }

  init() {}

  /// The scope with the given identifier.
  public subscript(scopeID: JSScopeID) -> JSScope {
    scopes[Int(scopeID.index)]
  }

  /// The binding with the given identifier.
  public subscript(bindingID: JSBindingID) -> JSBinding {
    bindings[Int(bindingID.index)]
  }

  /// The scope of the `script` or `module`.
  public var rootScope: JSScopeID { JSScopeID(index: 0) }

  /// The scopes `node` opens, outermost first: none for most nodes, two for a named function
  /// expression (`functionName`, then `function`).
  public func scopes(openedBy node: JSNodeID) -> [JSScopeID] {
    guard let first = firstScopeByNode[node] else { return [] }
    var result: [JSScopeID] = []
    var index = Int(first.index)
    while index < scopes.count, scopes[index].node == node {
      result.append(JSScopeID(index: UInt32(index)))
      index += 1
    }
    return result
  }

  /// The binding a declaring `identifier` (or class element `privateName`) creates or redeclares.
  /// A class declaration's name gives the binding in the enclosing scope, not the `className`
  /// binding inside the class, which has the same node.
  public func binding(declaredBy node: JSNodeID) -> JSBindingID? {
    bindingByNode[node]
  }

  /// The reference an `identifier` or `privateName` makes, if it is one. A `var` declaration's
  /// name with an initializer is both a declaration and a reference.
  public func reference(at node: JSNodeID) -> JSReference? {
    referenceIndexByNode[node].map { references[$0] }
  }
}
