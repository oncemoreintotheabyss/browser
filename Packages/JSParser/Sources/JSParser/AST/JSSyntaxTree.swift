/// A parsed Script or Module.
///
/// The tree is flat: every node is an element of `nodes`, and a node names its children by index.
/// Nothing in it is a reference type, so walking it costs no retain or release.
public struct JSSyntaxTree: Sendable, Hashable {
  /// Every node. Children come before their parents; `root` is the `program`.
  public private(set) var nodes: [JSNode] = []

  /// The children of every node that has a list of them, back to back. A `JSNodeList` is a slice.
  public private(set) var listItems: [JSNodeID] = []

  /// Identifier names, each once. Also holds BigInt digits and regular expression text.
  public private(set) var names: [String] = []

  /// String and template values, as UTF-16 code units. They may hold lone surrogates.
  public private(set) var strings: [[UInt16]] = []

  /// The `program` node.
  public internal(set) var root = JSNodeID(index: 0)

  /// The decorators of each decorated `classDeclaration`, `classExpression`, `methodDefinition`, and
  /// `propertyDefinition`: the expression after each `@`, in source order. They are kept beside the
  /// nodes rather than in them, so that nodes stay small; few classes are decorated.
  public private(set) var decoratorsByNode: [JSNodeID: JSNodeList] = [:]

  /// The decorators of a class or class element; empty if it has none.
  public func decorators(of nodeID: JSNodeID) -> JSNodeList {
    decoratorsByNode[nodeID] ?? .empty
  }

  /// The node with the given identifier.
  public subscript(nodeID: JSNodeID) -> JSNode {
    nodes[Int(nodeID.index)]
  }

  /// The children in `list`, in source order.
  public subscript(list: JSNodeList) -> ArraySlice<JSNodeID> {
    let start = Int(list.start)
    return listItems[start..<(start + Int(list.count))]
  }

  /// The name with the given identifier.
  public func name(_ nameID: JSNameID) -> String {
    names[Int(nameID.index)]
  }

  /// The string with the given identifier.
  public func string(_ stringID: JSStringID) -> [UInt16] {
    strings[Int(stringID.index)]
  }

  mutating func append(_ node: JSNode) -> JSNodeID {
    nodes.append(node)
    return JSNodeID(index: UInt32(nodes.count - 1))
  }

  mutating func replaceKind(of nodeID: JSNodeID, with kind: JSNodeKind) {
    nodes[Int(nodeID.index)].kind = kind
  }

  mutating func appendList(_ items: ArraySlice<JSNodeID>) -> JSNodeList {
    guard !items.isEmpty else { return .empty }
    let start = listItems.count
    listItems.append(contentsOf: items)
    return JSNodeList(start: UInt32(start), count: UInt32(items.count))
  }

  mutating func setDecorators(_ decorators: JSNodeList, of nodeID: JSNodeID) {
    guard !decorators.isEmpty else { return }
    decoratorsByNode[nodeID] = decorators
  }

  mutating func appendName(_ name: String) -> JSNameID {
    names.append(name)
    return JSNameID(index: UInt32(names.count - 1))
  }

  mutating func appendString(_ string: [UInt16]) -> JSStringID {
    strings.append(string)
    return JSStringID(index: UInt32(strings.count - 1))
  }
}
