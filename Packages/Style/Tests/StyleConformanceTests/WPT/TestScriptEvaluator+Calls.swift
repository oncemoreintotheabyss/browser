import DOM
import Style
import StyleOutput

extension TestScriptEvaluator {
  /// The functions the scripts call.
  fileprivate func callName(_ callee: TestScriptExpression) -> String? {
    switch callee {
    case .name(let name): name
    case .member(.name("document"), let name): "document." + name
    case .member(.name("window"), let name): name
    default: nil
    }
  }
}

extension TestScriptEvaluator {
  func call(_ callee: TestScriptExpression, _ arguments: [Value?]) throws -> Value? {
    guard let name = callName(callee) else { throw Failure(description: "unsupported call") }
    switch name {
    case "document.getElementById":
      guard case .string(let id)? = arguments.first,
        let element = dom.element(withID: id, in: document)
      else { throw Failure(description: "no element \(String(describing: arguments.first))") }
      return .element(element)
    case "getComputedStyle":
      guard case .element(let element)? = arguments.first else {
        throw Failure(description: "getComputedStyle without an element")
      }
      return .style(element, pseudoElement: try pseudoElement(arguments.dropFirst().first ?? nil))
    case "assert_background_color", "assert_not_background_color", "assert_color":
      let element = try self.element(arguments.first ?? nil)
      let property = name == "assert_color" ? "color" : "backgroundColor"
      let actual = try computedValue(property, of: element, pseudoElement: nil)
      try check(
        actual, arguments.dropFirst().first ?? nil, equal: name != "assert_not_background_color")
      return nil
    case "assert_equals", "assert_not_equals":
      guard arguments.count >= 2 else { throw Failure(description: "\(name) needs two values") }
      try check(arguments[0], arguments[1], equal: name == "assert_equals")
      return nil
    default:
      throw Failure(description: "unsupported function \(name)")
    }
  }

  private func check(_ actual: Value?, _ expected: Value?, equal: Bool) throws {
    guard (actual == expected) == equal else {
      let relation = equal ? "is not" : "is"
      throw Failure(
        description: "\(String(describing: actual)) \(relation) \(String(describing: expected))")
    }
  }

  private func check(_ actual: String, _ expected: Value?, equal: Bool) throws {
    try check(.string(actual), expected, equal: equal)
  }

  /// An element, or the element with an ID.
  private func element(_ value: Value?) throws -> NodeID {
    switch value {
    case .element(let element)?: return element
    case .string(let id)?:
      guard let element = dom.element(withID: id, in: document) else {
        throw Failure(description: "no element #\(id)")
      }
      return element
    default:
      throw Failure(description: "not an element")
    }
  }

  private func pseudoElement(_ value: Value?) throws -> StyleOutput.PseudoElement? {
    switch value {
    case nil: return nil
    case .string("::before")?, .string(":before")?: return .before
    case .string("::after")?, .string(":after")?: return .after
    default: throw Failure(description: "unsupported pseudo-element")
    }
  }

  /// What `getComputedStyle()` gives for a property named in camel case:
  /// colors are resolved against `color`, as the resolved value of a color
  /// property is its used value (CSSOM, section 9).
  func computedValue(
    _ name: String,
    of element: NodeID,
    pseudoElement: StyleOutput.PseudoElement?
  ) throws -> String {
    let cssName = name.unicodeScalars.map {
      ("A"..."Z").contains($0) ? "-" + String($0).lowercased() : String($0)
    }.joined()
    guard let property = StyleProperty(rawValue: cssName) else {
      throw Failure(description: "unsupported property \(name)")
    }
    let style = try self.style(of: element, pseudoElement: pseudoElement)
    let value = ComputedValueSerialization.value(of: property, in: style)
    guard value == "currentcolor" else { return value }
    return ComputedValueSerialization.value(of: .color, in: style)
  }

  private func style(of element: NodeID, pseudoElement: StyleOutput.PseudoElement?) throws
    -> ComputedStyle
  {
    guard let node = styled.styledNode(for: element) else {
      throw Failure(description: "element has no style")
    }
    guard let pseudoElement else { return styled.tree.style(of: node) }
    let generated = styled.tree.children(of: node).first {
      styled.tree.origin(of: $0).pseudoElement == pseudoElement
    }
    guard let generated else { throw Failure(description: "no \(pseudoElement)") }
    return styled.tree.style(of: generated)
  }
}
