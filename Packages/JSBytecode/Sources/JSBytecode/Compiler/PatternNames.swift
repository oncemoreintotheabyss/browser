import JSParser

/// The identifiers a binding pattern declares (BoundNames).
///
/// ECMA-262 section 8.2.1: <https://tc39.es/ecma262/#sec-static-semantics-boundnames>
enum PatternNames {
  static func identifiers(in pattern: JSNodeID, tree: JSSyntaxTree) -> [JSNodeID] {
    var result: [JSNodeID] = []
    var pending = [pattern]
    while let node = pending.popLast() {
      switch tree[node].kind {
      case .identifier: result.append(node)
      case .arrayPattern(let elements): pending.append(contentsOf: tree[elements].reversed())
      case .objectPattern(let properties): pending.append(contentsOf: tree[properties].reversed())
      case .assignmentPattern(let left, _): pending.append(left)
      case .restElement(let argument): pending.append(argument)
      case .property(_, let value, _, _): pending.append(value)
      default: break
      }
    }
    return result
  }
}
