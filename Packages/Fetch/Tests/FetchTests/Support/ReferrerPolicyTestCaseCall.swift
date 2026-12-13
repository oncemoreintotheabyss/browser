import JSParser

/// The `TestCase([...], ...)` call in a generated referrer-policy page's script, read with
/// JSParser: its first argument, an array of object literals, one scenario each. No script
/// runs.
struct ReferrerPolicyTestCaseCall {
  /// One object literal: its members whose values are string literals, and its members whose
  /// values are arrays of object literals, each kept the same way.
  struct Literal {
    var strings: [String: String] = [:]
    var lists: [String: [[String: String]]] = [:]
  }

  var scenarios: [Literal]

  /// Nil when the script makes no `TestCase(...)` call with an array as its first argument.
  init?(script: String) throws {
    let tree = try JSParser(source: script, sourceType: .script).parse()
    guard let array = Self.firstArgument(in: tree),
      case .arrayExpression(let elements) = tree[array].kind
    else { return nil }

    scenarios = tree[elements].map { Self.literal($0, in: tree) }
  }

  private static func firstArgument(in tree: JSSyntaxTree) -> JSNodeID? {
    for node in tree.nodes {
      guard case .callExpression(let callee, let arguments, _) = node.kind,
        case .identifier(let name) = tree[callee].kind,
        tree.name(name) == "TestCase"
      else { continue }

      return tree[arguments].first
    }
    return nil
  }

  private static func literal(_ object: JSNodeID, in tree: JSSyntaxTree) -> Literal {
    var literal = Literal()
    guard case .objectExpression(let properties) = tree[object].kind else { return literal }

    for property in tree[properties] {
      guard case .property(let key, let value, _, _) = tree[property].kind,
        let name = string(key, in: tree)
      else { continue }

      if let text = string(value, in: tree) {
        literal.strings[name] = text
      } else if case .arrayExpression(let elements) = tree[value].kind {
        literal.lists[name] = tree[elements].map { Self.literal($0, in: tree).strings }
      }
    }
    return literal
  }

  private static func string(_ node: JSNodeID, in tree: JSSyntaxTree) -> String? {
    guard case .stringLiteral(let value) = tree[node].kind else { return nil }

    return String(decoding: tree.string(value), as: UTF16.self)
  }
}
