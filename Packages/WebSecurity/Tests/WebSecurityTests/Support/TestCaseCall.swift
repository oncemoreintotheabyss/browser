import JSParser

/// The `TestCase([...], ...)` call in a generated security-features page's script, read with
/// JSParser: its first argument, an array of object literals, one scenario each. A scenario
/// keeps its members whose values are string literals. No script runs.
struct TestCaseCall {
  var scenarios: [[String: String]]

  /// Nil when the script makes no `TestCase(...)` call with an array as its first argument.
  init?(script: String) throws {
    let tree = try JSParser(source: script, sourceType: .script).parse()
    guard let array = Self.firstArgument(in: tree),
      case .arrayExpression(let elements) = tree[array].kind
    else { return nil }

    scenarios = tree[elements].map { Self.stringMembers(of: $0, in: tree) }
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

  private static func stringMembers(of object: JSNodeID, in tree: JSSyntaxTree)
    -> [String: String]
  {
    guard case .objectExpression(let properties) = tree[object].kind else { return [:] }

    var members: [String: String] = [:]
    for property in tree[properties] {
      guard case .property(let key, let value, _, _) = tree[property].kind,
        let name = string(key, in: tree),
        let text = string(value, in: tree)
      else { continue }

      members[name] = text
    }
    return members
  }

  private static func string(_ node: JSNodeID, in tree: JSSyntaxTree) -> String? {
    guard case .stringLiteral(let value) = tree[node].kind else { return nil }

    return String(decoding: tree.string(value), as: UTF16.self)
  }
}
