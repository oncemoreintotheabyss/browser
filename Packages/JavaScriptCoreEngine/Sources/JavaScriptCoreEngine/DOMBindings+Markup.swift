import DOM
import DocumentParser

/// Native functions for markup: `innerHTML` and `outerHTML`, through `DocumentParser`.
///
/// https://html.spec.whatwg.org/multipage/dynamic-markup-insertion.html#dom-element-innerhtml
extension DOMBindings {
  func installMarkupFunctions() {
    define("innerHTML") { [unowned self] arguments in
      .string(arguments.node(0).map { self.host.tree.serializeHTMLFragment(of: $0) })
    }
    define("outerHTML") { [unowned self] arguments in
      .string(arguments.node(0).map { self.host.tree.serializeHTML(of: $0) })
    }
    define("setInnerHTML") { [unowned self] arguments in
      guard let element = arguments.node(0) else { return .nothing }
      self.host.tree.parseFragment(arguments.string(1), into: element)
      // The fragment parser's scripts never run.
      self.markScriptsStarted(in: element)
      self.treeDidChange()
      return .nothing
    }
    define("parseHTMLDocument") { [unowned self] arguments in
      let document = self.host.tree.parseDocument(arguments.string(0))
      // `DOMParser`'s scripts are marked unexecutable.
      self.markScriptsStarted(in: document)
      return .node(document)
    }
  }
}
