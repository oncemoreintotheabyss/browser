import Foundation
import JSParser

/// One `promise_test` of a generated `fetch/metadata/generated/` page, read with JSParser: the
/// origins its `makeRequestURL(key, [...])` redirects through, the `init` it passes to
/// `induceRequest`, and what it asserts of the headers `record-headers.py` recorded. No script
/// runs.
struct FetchMetadataPromiseTest {
  /// One assertion on the recorded headers, by lowercase header name.
  enum Assertion: Equatable {
    case present(String)
    case absent(String)
    case values(String, [String])
  }

  var name: String
  /// The names `helper.sub.js` gives origins: `httpsOrigin`, `httpCrossSite`, and the rest.
  var origins: [String] = []
  /// The `init` object's string members: `mode`, `credentials`.
  var requestInit: [String: String] = [:]
  var assertions: [Assertion] = []
  /// Whether the test does something this reading does not know, such as passing
  /// `makeRequestURL` search parameters; such a test is counted as failing.
  var isUnderstood = true

  /// Every `promise_test(function, name)` in `script`, in order. Read on a thread of its own:
  /// the parser is recursive, and in a debug build the cooperative pool's small stacks hold
  /// too few levels of these pages' nested callbacks.
  static func all(in script: String) async throws -> [FetchMetadataPromiseTest] {
    try await withCheckedThrowingContinuation { continuation in
      let thread = Thread { continuation.resume(with: Result { try parse(script) }) }
      thread.stackSize = 16 << 20
      thread.start()
    }
  }

  private static func parse(_ script: String) throws -> [FetchMetadataPromiseTest] {
    let tree = try JSParser(source: script, sourceType: .script).parse()
    let calls = tree.nodes.compactMap { Call(node: $0, in: tree) }
    return calls.filter { $0.callee == "promise_test" }.compactMap { promiseTest in
      guard let nameNode = promiseTest.arguments.last,
        let name = string(nameNode, in: tree)
      else { return nil }

      var test = FetchMetadataPromiseTest(name: name)
      let inner = calls.filter { $0.isInside(promiseTest) }
      for call in inner where !test.read(call, in: tree) { test.isUnderstood = false }
      return test
    }
  }

  /// Takes in what `call` says; false when it is a call this reading knows but its arguments
  /// are not the shape it knows.
  private mutating func read(_ call: Call, in tree: JSSyntaxTree) -> Bool {
    let arguments = call.arguments
    switch call.callee {
    case "assert_array_equals":
      guard let header = Self.computedKey(arguments.first, in: tree),
        let values = Self.strings(arguments.dropFirst().first, in: tree)
      else { return false }

      assertions.append(.values(header, values))
    case "assert_not_own_property":
      guard let header = Self.secondString(arguments, in: tree) else { return false }

      assertions.append(.absent(header))
    case "assert_own_property":
      guard let header = Self.secondString(arguments, in: tree) else { return false }

      assertions.append(.present(header))
    case "induceRequest":
      guard arguments.count == 2 else { return false }

      requestInit = Self.stringMembers(arguments[1], in: tree)
    case "makeRequestURL":
      guard arguments.count == 2, let names = Self.strings(arguments.last, in: tree) else {
        return false
      }

      origins = names
    default:
      break
    }
    return true
  }

  /// A call whose callee is a plain identifier, with the source range it spans.
  private struct Call {
    let callee: String
    let arguments: [JSNodeID]
    let range: JSSourceRange

    init?(node: JSNode, in tree: JSSyntaxTree) {
      guard case .callExpression(let callee, let arguments, _) = node.kind,
        case .identifier(let name) = tree[callee].kind
      else { return nil }

      self.callee = tree.name(name)
      self.arguments = Array(tree[arguments])
      range = node.range
    }

    func isInside(_ other: Call) -> Bool {
      range != other.range && range.start >= other.range.start && range.end <= other.range.end
    }
  }

  private static func string(_ node: JSNodeID, in tree: JSSyntaxTree) -> String? {
    guard case .stringLiteral(let value) = tree[node].kind else { return nil }

    return String(decoding: tree.string(value), as: UTF16.self)
  }

  private static func secondString(_ arguments: [JSNodeID], in tree: JSSyntaxTree) -> String? {
    guard arguments.count == 2 else { return nil }

    return string(arguments[1], in: tree)
  }

  /// An array literal of string literals.
  private static func strings(_ node: JSNodeID?, in tree: JSSyntaxTree) -> [String]? {
    guard let node, case .arrayExpression(let elements) = tree[node].kind else { return nil }

    let values = tree[elements].compactMap { string($0, in: tree) }
    return values.count == Int(elements.count) ? values : nil
  }

  /// `headers['name']`: the name.
  private static func computedKey(_ node: JSNodeID?, in tree: JSSyntaxTree) -> String? {
    guard let node, case .memberExpression(_, let property, true, _) = tree[node].kind else {
      return nil
    }

    return string(property, in: tree)
  }

  /// An object literal's members whose values are string literals.
  private static func stringMembers(_ node: JSNodeID, in tree: JSSyntaxTree) -> [String: String] {
    guard case .objectExpression(let properties) = tree[node].kind else { return [:] }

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
}
