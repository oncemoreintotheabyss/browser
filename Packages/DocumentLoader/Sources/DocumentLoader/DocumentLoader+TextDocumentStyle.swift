import DOM
import Infra

/// The style sheet a text document gets in its `head`, so that long lines wrap instead of
/// running off the right edge: the user agent sheet gives `pre` `white-space: pre`.
///
/// HTML lets the user agent add content to the synthesized document's `head`, "e.g., linking
/// to a style sheet". The declarations are the ones Chromium puts on the `pre`.
///
/// https://html.spec.whatwg.org/multipage/document-lifecycle.html#read-text
extension DocumentLoader {
  static let textDocumentStyleSheet = "pre { word-wrap: break-word; white-space: pre-wrap; }"

  static func addTextDocumentStyle(to document: NodeID, in dom: inout DOMTree) {
    guard let head = dom.elements(withTagName: "head", in: document).first else { return }
    let style = dom.createElement(localName: "style", namespace: .htmlNamespace, in: document)
    let text = dom.createTextNode(textDocumentStyleSheet, in: document)
    _ = try? dom.append(text, to: style)
    _ = try? dom.append(style, to: head)
  }
}
