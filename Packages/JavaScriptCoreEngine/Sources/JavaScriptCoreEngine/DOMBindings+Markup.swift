import DOM
import DocumentParser

/// Native functions for markup: `innerHTML` and `outerHTML`, through `DocumentParser`.
///
/// https://html.spec.whatwg.org/multipage/dynamic-markup-insertion.html#dom-element-innerhtml
extension DOMBindings {
  func installMarkupFunctions() {
    define("innerHTML") { arguments in
      .string(arguments.node(0).map { self.host.tree.serializeHTMLFragment(of: $0) })
    }
    define("outerHTML") { arguments in
      .string(arguments.node(0).map { self.host.tree.serializeHTML(of: $0) })
    }
    define("setInnerHTML") { arguments in
      guard let element = arguments.node(0) else { return .nothing }
      self.host.tree.parseFragment(arguments.string(1), into: element)
      self.updateFrames()
      return .nothing
    }
    define("parseHTMLDocument") { arguments in
      .node(self.host.tree.parseDocument(arguments.string(0)))
    }
  }
}
