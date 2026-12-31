import DOM
import ScriptEngineInterface

/// Native functions behind `element.style`: the page's ``StyleDeclarationParsing`` parses
/// and serializes, and the element's `style` attribute is the only place the declarations
/// are kept. Each function reads the attribute, and one that changes the declarations
/// writes their serialization back. `CSS.supports()` asks the same parser.
///
/// https://drafts.csswg.org/cssom/#the-elementcssinlinestyle-mixin
extension DOMBindings {
  func installStyleDeclarationFunctions() {
    define("hasStyleDeclarations") { [unowned self] _ in
      .boolean(self.host.styleDeclarations != nil)
    }
    // `isStyleProperty(name)`: whether the page supports the property.
    define("isStyleProperty") { [unowned self] arguments in
      .boolean(self.host.styleDeclarations?.longhands(of: arguments.string(0)).isEmpty == false)
    }
    define("styleNames") { [unowned self] arguments in
      .strings(arguments.node(0).map { self.styleDeclarations(of: $0).map(\.property) } ?? [])
    }
    define("styleValue") { [unowned self] arguments in
      guard let element = arguments.node(0), let parser = self.host.styleDeclarations else {
        return .string("")
      }
      return .string(parser.value(of: arguments.string(1), in: self.styleDeclarations(of: element)))
    }
    define("stylePriority") { [unowned self] arguments in
      guard let element = arguments.node(0) else { return .string("") }
      return .string(self.stylePriority(of: arguments.string(1), on: element))
    }
    define("styleText") { [unowned self] arguments in
      guard let element = arguments.node(0), let parser = self.host.styleDeclarations else {
        return .string("")
      }
      return .string(parser.serialize(self.styleDeclarations(of: element)))
    }
    // `CSS.supports(property, value)` and `CSS.supports(conditionText)`.
    define("supportsProperty") { [unowned self] arguments in
      .boolean(
        self.host.styleDeclarations?.supports(
          property: arguments.string(0), value: arguments.string(1)) ?? false)
    }
    define("supportsCondition") { [unowned self] arguments in
      .boolean(self.host.styleDeclarations?.supports(condition: arguments.string(0)) ?? false)
    }
    installStyleDeclarationMutations()
  }

  private func installStyleDeclarationMutations() {
    // `setStyleText(element, text)`: the `cssText` setter.
    define("setStyleText") { [unowned self] arguments throws(DOMError) in
      guard let element = arguments.node(0), let parser = self.host.styleDeclarations else {
        return .nothing
      }
      try self.setStyleDeclarations(parser.declarations(in: arguments.string(1)), of: element)
      return .nothing
    }
    // `setStyleProperty(element, property, value, important)`.
    define("setStyleProperty") { [unowned self] arguments throws(DOMError) in
      guard let element = arguments.node(0) else { return .nothing }
      try self.setStyleProperty(
        arguments.string(1), to: arguments.string(2), important: arguments.boolean(3),
        on: element)
      return .nothing
    }
    // `removeStyleProperty(element, property)`: the value it had.
    define("removeStyleProperty") { [unowned self] arguments throws(DOMError) in
      guard let element = arguments.node(0) else { return .string("") }
      return .string(try self.removeStyleProperty(arguments.string(1), from: element))
    }
  }

  /// The declarations of the element's `style` attribute; none when the page's Content
  /// Security Policy blocked it.
  private func styleDeclarations(of element: NodeID) -> [StyleDeclaration] {
    guard let parser = host.styleDeclarations,
      !inlineStyleChecks.blockedAttributes.contains(element)
    else { return [] }
    return parser.declarations(in: host.tree.dom.attribute("style", of: element) ?? "")
  }

  private func setStyleDeclarations(
    _ declarations: [StyleDeclaration], of element: NodeID
  ) throws(DOMError) {
    guard let parser = host.styleDeclarations else { return }
    try host.tree.dom.setAttribute("style", parser.serialize(declarations), on: element)
    styleAttributeWasWritten(on: element)
  }

  /// `getPropertyPriority()`: "important" when every longhand the property sets is declared
  /// and important.
  ///
  /// https://drafts.csswg.org/cssom/#dom-cssstyledeclaration-getpropertypriority
  private func stylePriority(of property: String, on element: NodeID) -> String {
    guard let longhands = host.styleDeclarations?.longhands(of: property), !longhands.isEmpty
    else { return "" }
    let declarations = styleDeclarations(of: element)
    let important = longhands.allSatisfy { longhand in
      declarations.contains { $0.property == longhand && $0.isImportant }
    }
    return important ? "important" : ""
  }

  /// `setProperty()` once the bindings have checked its arguments: each declaration the
  /// value gives replaces the one of its property where it stands, or is appended.
  ///
  /// https://drafts.csswg.org/cssom/#dom-cssstyledeclaration-setproperty
  private func setStyleProperty(
    _ property: String, to value: String, important: Bool, on element: NodeID
  ) throws(DOMError) {
    guard let parsed = host.styleDeclarations?.declarations(setting: property, to: value) else {
      return
    }
    var declarations = styleDeclarations(of: element)
    for var declaration in parsed {
      declaration.isImportant = important
      if let index = declarations.firstIndex(where: { $0.property == declaration.property }) {
        declarations[index] = declaration
      } else {
        declarations.append(declaration)
      }
    }
    try setStyleDeclarations(declarations, of: element)
  }

  /// `removeProperty()`: the value the property had, its longhands removed.
  ///
  /// https://drafts.csswg.org/cssom/#dom-cssstyledeclaration-removeproperty
  private func removeStyleProperty(
    _ property: String, from element: NodeID
  ) throws(DOMError) -> String {
    guard let parser = host.styleDeclarations else { return "" }
    let declarations = styleDeclarations(of: element)
    let value = parser.value(of: property, in: declarations)
    let longhands = Set(parser.longhands(of: property))
    let kept = declarations.filter { !longhands.contains($0.property) }
    if kept.count != declarations.count { try setStyleDeclarations(kept, of: element) }
    return value
  }
}
