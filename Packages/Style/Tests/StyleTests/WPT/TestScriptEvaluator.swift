import DOM
import Style
import StyleOutput

/// Runs the cases of a parsed test script against a styled document:
/// `getElementById`, `getComputedStyle`, the color properties it reads,
/// and the assertions of `testharness.js` and the folder's `common.js`.
struct TestScriptEvaluator {
  let dom: DOMTree
  let document: NodeID
  let styled: StyledDocument

  struct Failure: Error, CustomStringConvertible {
    var description: String
  }

  /// One `test(function() { ... }, name)`.
  struct Case {
    var name: String
    var body: [TestScriptStatement]?
  }

  /// The cases of a script. A case of another kind (`promise_test`) has
  /// no body and cannot pass.
  static func cases(_ statements: [TestScriptStatement]) -> [Case] {
    statements.compactMap { statement in
      guard case .expression(.call(.name(let function), let arguments)) = statement,
        function.hasSuffix("test"), arguments.count >= 2,
        case .string(let name) = arguments[1]
      else { return nil }
      if function == "test", case .function(let body) = arguments[0] {
        return Case(name: name, body: body)
      }
      return Case(name: name, body: nil)
    }
  }

  enum Value: Equatable {
    case element(NodeID)
    case number(Double)
    case string(String)
    case style(NodeID, pseudoElement: StyleOutput.PseudoElement?)
  }

  /// The constants of the folder's `common.js`.
  private static let constants = [
    "GREEN": "rgb(0, 128, 0)", "LIME": "rgb(0, 255, 0)", "RED": "rgb(255, 0, 0)",
  ]

  func run(_ statements: [TestScriptStatement], variables: [String: Value] = [:]) throws {
    var variables = variables
    for statement in statements {
      switch statement {
      case .declaration(let name, let value):
        variables[name] = try evaluate(value, variables)
      case .expression(let expression):
        _ = try evaluate(expression, variables)
      case .loop(let name, let from, let through, let body):
        guard from <= through else { continue }
        for index in from...through {
          try run(body, variables: variables.merging([name: .number(Double(index))]) { $1 })
        }
      case .unsupported(let description):
        throw Failure(description: "unsupported statement: \(description)")
      }
    }
  }

  private func evaluate(_ expression: TestScriptExpression, _ variables: [String: Value]) throws
    -> Value?
  {
    switch expression {
    case .call(let callee, let arguments):
      let values = try arguments.map { try evaluate($0, variables) }
      return try call(callee, values)
    case .member(.name("document"), let property):
      return try documentMember(property)
    case .member(let object, let property):
      switch try evaluate(object, variables) {
      case .style(let element, let pseudoElement)?:
        return .string(try computedValue(property, of: element, pseudoElement: pseudoElement))
      case .element(let element)? where property == "offsetWidth":
        return .number(try offsetWidth(of: element))
      default:
        throw Failure(description: "unsupported member \(property)")
      }
    case .name(let name):
      if let value = variables[name] { return value }
      if let value = Self.constants[name] { return .string(value) }
      throw Failure(description: "unknown name \(name)")
    case .number(let number):
      return .number(number)
    case .string(let string):
      return .string(string)
    case .template(let parts):
      return .string(
        parts.map { part in
          switch part {
          case .text(let text): text
          case .name(let name):
            switch variables[name] {
            case .number(let number): String(Int(number))
            case .string(let string): string
            default: ""
            }
          }
        }.joined())
    case .function, .unsupported:
      throw Failure(description: "unsupported expression")
    }
  }

  /// `document.documentElement` and `document.body`.
  private func documentMember(_ property: String) throws -> Value {
    let root = dom.children(of: document).first { dom.kind(of: $0) == .element }
    switch property {
    case "documentElement":
      if let root { return .element(root) }
    case "body":
      let body = root.flatMap { root in
        dom.children(of: root).first { dom.localName(of: $0) == "body" }
      }
      if let body { return .element(body) }
    default:
      break
    }
    throw Failure(description: "unsupported document.\(property)")
  }
}
