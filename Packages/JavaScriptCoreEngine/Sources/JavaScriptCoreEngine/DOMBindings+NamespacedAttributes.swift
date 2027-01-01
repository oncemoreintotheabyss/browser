import DOM

/// Native functions for `Element`'s namespaced attribute methods: `getAttributeNS()`,
/// `setAttributeNS()`, `removeAttributeNS()`, and `hasAttributeNS()`, through the DOM's own.
/// The binding script has already turned an empty namespace into null.
///
/// https://dom.spec.whatwg.org/#dom-element-getattributens
extension DOMBindings {
  func installNamespacedAttributeFunctions() {
    // `getAttributeNS(element, namespace, localName)`.
    define("getAttributeNS") { [unowned self] arguments in
      guard let element = arguments.node(0) else { return .string(nil) }
      return .string(
        self.host.tree.dom.attribute(
          localName: arguments.string(2), namespace: arguments.optionalString(1), of: element))
    }
    // `setAttributeNS(element, namespace, qualifiedName, value)`.
    define("setAttributeNS") { [unowned self] arguments throws(DOMError) in
      guard let element = arguments.node(0) else { return .nothing }
      let namespace = arguments.optionalString(1)
      try self.host.tree.dom.setAttribute(
        qualifiedName: arguments.string(2), namespace: namespace, value: arguments.string(3),
        on: element)
      if namespace == nil { self.attributeChanged(arguments.string(2), of: element) }
      return .nothing
    }
    // `removeAttributeNS(element, namespace, localName)`.
    define("removeAttributeNS") { [unowned self] arguments in
      guard let element = arguments.node(0) else { return .nothing }
      let namespace = arguments.optionalString(1)
      let removed = self.host.tree.dom.removeAttribute(
        localName: arguments.string(2), namespace: namespace, from: element)
      if removed != nil, namespace == nil {
        self.attributeChanged(arguments.string(2), of: element, isRemoval: true)
      }
      return .nothing
    }
    // `hasAttributeNS(element, namespace, localName)`.
    define("hasAttributeNS") { [unowned self] arguments in
      guard let element = arguments.node(0) else { return .boolean(false) }
      let value = self.host.tree.dom.attribute(
        localName: arguments.string(2), namespace: arguments.optionalString(1), of: element)
      return .boolean(value != nil)
    }
  }

  /// Lets the frames, images, media, links, and inline styles that watch an attribute in no
  /// namespace know that `name` changed on `element`, as `setAttribute()` and `removeAttribute()` do.
  func attributeChanged(_ name: String, of element: NodeID, isRemoval: Bool = false) {
    frameAttributeChanged(name, of: element, isRemoval: isRemoval)
    imageAttributeChanged(name, of: element)
    if !isRemoval { mediaAttributeChanged(name, of: element) }
    linkAttributeChanged(name, of: element)
    nonceAttributeChanged(name, of: element)
    eventHandlerAttributeChanged(name, of: element)
    styleAttributeChanged(name, of: element)
  }

  /// Sets or clears the event handler of an HTML element whose `on<type>` attribute changed,
  /// which `Bindings/EventHandlerAttributes.js` compiles when it is first asked for.
  private func eventHandlerAttributeChanged(_ name: String, of element: NodeID) {
    guard name.hasPrefix("on"), host.tree.dom.namespaceURI(of: element) == .htmlNamespace
    else { return }
    shared.invokeMethod(
      "eventHandlerAttributeChanged", withArguments: [handle(for: element), name])
  }

  /// Sets the [[CryptographicNonce]] slot of an HTML, SVG, or MathML element whose `nonce`
  /// attribute changed, which `Bindings/HTMLOrSVGElement.js` keeps.
  private func nonceAttributeChanged(_ name: String, of element: NodeID) {
    let namespaces: [String?] = [.htmlNamespace, .mathMLNamespace, .svgNamespace]
    guard name.asciiLowercased() == "nonce",
      namespaces.contains(host.tree.dom.namespaceURI(of: element))
    else { return }
    shared.invokeMethod("nonceAttributeChanged", withArguments: [handle(for: element)])
  }
}
