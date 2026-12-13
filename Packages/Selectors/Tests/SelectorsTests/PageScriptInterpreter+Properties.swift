import DOM
import Foundation
import Selectors

extension PageScriptInterpreter {
  /// The methods each kind of value has. Reading one gives a built-in
  /// function bound to the value.
  private static let arrayMethods: Set<String> = [
    "forEach", "includes", "indexOf", "join", "map", "sort",
  ]
  private static let stringMethods: Set<String> = [
    "endsWith", "includes", "replace", "startsWith", "trim",
  ]
  private static let nodeMethods: Set<String> = [
    "closest", "getAttribute", "getElementById", "hasAttribute", "matches", "querySelector",
    "querySelectorAll",
  ]

  /// `object.name`.
  func property(_ name: String, of object: PageScriptValue) throws -> PageScriptValue {
    switch object {
    case .array(let elements):
      if name == "length" { return .number(Double(elements.count)) }
      return Self.arrayMethods.contains(name)
        ? .function(.builtIn(name, receiver: object)) : .undefined
    case .string(let text):
      if name == "length" { return .number(Double(text.utf16.count)) }
      return Self.stringMethods.contains(name)
        ? .function(.builtIn(name, receiver: object)) : .undefined
    case .node(let node):
      if Self.nodeMethods.contains(name) { return .function(.builtIn(name, receiver: object)) }
      return try property(name, of: node)
    case .object(let members):
      return members[name] ?? .undefined
    case .undefined, .null:
      throw PageScriptError.thrown(.string("TypeError: cannot read \(name) of \(object.text)"))
    case .boolean, .number, .function:
      return .undefined
    }
  }

  /// A property of an element or of the document.
  private func property(_ name: String, of node: NodeID) throws -> PageScriptValue {
    let tree = page.tree
    switch name {
    case "body", "head": return page.child(named: name).map { .node($0) } ?? .null
    case "compatMode":
      return .string(tree.mode(of: page.document) == .quirks ? "BackCompat" : "CSS1Compat")
    case "dataset": return .object(dataset(of: node))
    case "documentElement": return page.documentElement.map { .node($0) } ?? .null
    case "id": return .string(tree.id(of: node) ?? "")
    case "localName": return tree.localName(of: node).map { .string($0) } ?? .null
    case "outerHTML": return .string(page.outerHTML(of: node))
    case "parentNode": return tree.parent(of: node).map { .node($0) } ?? .null
    case "textContent": return tree.textContent(of: node).map { .string($0) } ?? .null
    case "title": return .string(page.title)
    default: throw PageScriptError.unsupported("the property \(name) of a node")
    }
  }

  /// An element's `data-*` attributes, by their names in camel case.
  private func dataset(of element: NodeID) -> [String: PageScriptValue] {
    var members: [String: PageScriptValue] = [:]
    for attribute in page.tree.attributes(of: element)
    where attribute.namespace == nil && attribute.localName.hasPrefix("data-") {
      let words = attribute.localName.dropFirst("data-".count).split(separator: "-")
      let name = words.enumerated().map { index, word in
        index == 0 ? String(word) : word.prefix(1).uppercased() + word.dropFirst()
      }.joined()
      members[name] = .string(attribute.value)
    }
    return members
  }

  /// Calls a built-in function, bound to `receiver` when it is a method.
  func callBuiltIn(_ name: String, receiver: PageScriptValue?, _ arguments: [PageScriptValue])
    throws -> PageScriptValue
  {
    switch receiver {
    case .array(let elements)?: return try callArrayMethod(name, elements, arguments)
    case .string(let text)?: return callStringMethod(name, text, arguments)
    case .node(let node)?: return try callNodeMethod(name, node, arguments)
    default: return try callGlobal(name, arguments)
    }
  }

  private func callArrayMethod(
    _ name: String,
    _ elements: [PageScriptValue],
    _ arguments: [PageScriptValue]
  ) throws -> PageScriptValue {
    let argument = arguments.first ?? .undefined
    switch name {
    case "forEach":
      for element in elements { _ = try call(argument, [element]) }
      return .undefined
    case "includes":
      return .boolean(elements.contains { $0.isStrictlyEqual(to: argument) })
    case "indexOf":
      return .number(Double(elements.firstIndex { $0.isStrictlyEqual(to: argument) } ?? -1))
    case "join":
      let separator = arguments.first.map(\.text) ?? ","
      return .string(elements.map(\.text).joined(separator: separator))
    case "map":
      return .array(try elements.map { try call(argument, [$0]) })
    default:
      // `sort()` without a comparison function compares as strings.
      return .array(elements.sorted { $0.text.utf16.lexicographicallyPrecedes($1.text.utf16) })
    }
  }

  private func callStringMethod(_ name: String, _ text: String, _ arguments: [PageScriptValue])
    -> PageScriptValue
  {
    let argument = arguments.first?.text ?? "undefined"
    switch name {
    case "endsWith": return .boolean(text.hasSuffix(argument))
    case "includes": return .boolean(text.contains(argument))
    case "replace":
      guard let range = text.range(of: argument) else { return .string(text) }
      let replacement = arguments.dropFirst().first?.text ?? "undefined"
      return .string(text.replacingCharacters(in: range, with: replacement))
    case "startsWith": return .boolean(text.hasPrefix(argument))
    default: return .string(text.trimmingCharacters(in: .whitespacesAndNewlines))
    }
  }

  private func callNodeMethod(_ name: String, _ node: NodeID, _ arguments: [PageScriptValue])
    throws -> PageScriptValue
  {
    let argument = arguments.first?.text ?? "undefined"
    switch name {
    case "getAttribute":
      return page.tree.attribute(argument, of: node).map { .string($0) } ?? .null
    case "getElementById":
      return page.tree.element(withID: argument, in: node).map { .node($0) } ?? .null
    case "hasAttribute":
      return .boolean(page.tree.attribute(argument, of: node) != nil)
    default:
      return try query(name, node, selectors(argument))
    }
  }

  /// The selector list of a query, or the `SyntaxError` it throws.
  private func selectors(_ text: String) throws -> SelectorList {
    guard let list = page.selectors(text) else {
      throw PageScriptError.thrown(.object(["name": .string("SyntaxError")]))
    }
    return list
  }

  private func query(_ name: String, _ node: NodeID, _ selectors: SelectorList) throws
    -> PageScriptValue
  {
    switch name {
    case "closest":
      return page.closest(node, matching: selectors).map { .node($0) } ?? .null
    case "matches":
      return .boolean(page.element(node, matches: selectors))
    case "querySelector":
      return page.elements(matching: selectors, in: node).first.map { .node($0) } ?? .null
    default:
      return .array(page.elements(matching: selectors, in: node).map { .node($0) })
    }
  }
}
