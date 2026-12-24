import JSParser

/// The `TestCase([...], ...)` call in a generated security-features page's script, read with
/// JSParser: its first argument, an array of object literals, one scenario each. A scenario
/// keeps its members whose values are string literals, and its `source_context_list`, the
/// nested contexts the scenario runs in. No script runs.
struct TestCaseCall {
  /// One entry of a scenario's `source_context_list`: a context such as `iframe` or
  /// `worker-classic-data`, and the policies delivered to it, each with its string members
  /// (`deliveryType`, `key`, `value`).
  struct SourceContext {
    var type: String
    var policyDeliveries: [[String: String]]
  }

  var scenarios: [[String: String]]
  /// Each scenario's source contexts, outermost first; empty for the top-level document.
  var sourceContextLists: [[SourceContext]]

  /// Nil when the script makes no `TestCase(...)` call with an array as its first argument.
  init?(script: String) throws {
    let tree = try DeepStack.run { try JSParser(source: script, sourceType: .script).parse() }
    guard let array = Self.firstArgument(in: tree),
      case .arrayExpression(let elements) = tree[array].kind
    else { return nil }

    scenarios = tree[elements].map { Self.stringMembers(of: $0, in: tree) }
    sourceContextLists = tree[elements].map { Self.sourceContexts(of: $0, in: tree) }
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

  private static func sourceContexts(of scenario: JSNodeID, in tree: JSSyntaxTree)
    -> [SourceContext]
  {
    guard let list = member("source_context_list", of: scenario, in: tree) else { return [] }

    return elements(of: list, in: tree).map { context in
      let deliveries = member("policyDeliveries", of: context, in: tree)
      return SourceContext(
        type: stringMembers(of: context, in: tree)["sourceContextType"] ?? "",
        policyDeliveries: deliveries.map { list in
          elements(of: list, in: tree).map { stringMembers(of: $0, in: tree) }
        } ?? []
      )
    }
  }

  private static func elements(of array: JSNodeID, in tree: JSSyntaxTree) -> [JSNodeID] {
    guard case .arrayExpression(let elements) = tree[array].kind else { return [] }

    return Array(tree[elements])
  }

  private static func member(_ name: String, of object: JSNodeID, in tree: JSSyntaxTree)
    -> JSNodeID?
  {
    guard case .objectExpression(let properties) = tree[object].kind else { return nil }

    for property in tree[properties] {
      guard case .property(let key, let value, _, _) = tree[property].kind,
        string(key, in: tree) == name
      else { continue }

      return value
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
