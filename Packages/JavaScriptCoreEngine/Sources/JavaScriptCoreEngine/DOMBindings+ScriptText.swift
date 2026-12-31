import DOM

/// A `script` element's script text: the text the parser or a Trusted Types sink gave it,
/// which is the only text it may run without asking the default policy when the page
/// requires trusted types.
///
/// https://w3c.github.io/trusted-types/dist/spec/#enforcement-in-scripts
extension DOMBindings {
  func installScriptTextFunctions() {
    // `setScriptText(script, text)`: a trusted sink gives the element `text`.
    define("setScriptText") { [unowned self] arguments in
      guard self.host.trustedTypes != nil, let element = arguments.node(0) else {
        return .nothing
      }
      self.scriptTexts[element] = arguments.string(1)
      return .nothing
    }
  }

  /// Called as a `script` element's wrapper is made, before a script can change its text:
  /// what it holds is what the parser gave it, or nothing for one a script created.
  func noteScriptText(of element: NodeID) {
    guard host.trustedTypes != nil, scriptTexts[element] == nil else { return }
    scriptTexts[element] = childTextContent(of: element)
  }

  /// "Prepare the script text": whether `element` may run, and the text to run when it is
  /// not the element's child text content. An element no script met still has its parser's
  /// text.
  ///
  /// https://w3c.github.io/trusted-types/dist/spec/#prepare-the-script-text
  func preparedScriptText(of element: NodeID) -> PreparedScriptText {
    let childText = childTextContent(of: element)
    guard let trusted = scriptTexts[element], trusted != childText else { return .childText }
    let compliant = shared.invokeMethod("compliantScriptText", withArguments: [childText])
    guard let compliant, compliant.isString, let text = compliant.toString() else {
      return .blocked
    }
    scriptTexts[element] = text
    return text == childText ? .childText : .replaced(text)
  }

  /// https://dom.spec.whatwg.org/#concept-child-text-content
  private func childTextContent(of element: NodeID) -> String {
    let dom = host.tree.dom
    return dom.children(of: element)
      .filter { [.text, .cdataSection].contains(dom.kind(of: $0)) }
      .compactMap { dom.data(of: $0) }
      .joined()
  }
}

/// What "prepare the script text" leaves a `script` element to run.
enum PreparedScriptText {
  /// The default policy gave nothing, so the element does not run.
  case blocked
  /// The element's child text content.
  case childText
  /// The text the default policy gave in place of the element's.
  case replaced(String)
}
