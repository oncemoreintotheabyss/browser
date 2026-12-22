import DOM

/// Native functions for the windows of the document's iframes, and the steps that keep them
/// in step with the tree after a mutation.
///
/// https://html.spec.whatwg.org/multipage/iframe-embed-object.html#the-iframe-element
extension DOMBindings {
  func installFrameFunctions() {
    define("contentWindow") { arguments in
      .object(arguments.node(0).flatMap { self.childWindows.window(of: $0) })
    }
    define("frameCount") { _ in .number(self.childWindows.count) }
  }

  /// Gives each newly connected iframe its window and fires its `load`, as HTML's iframe
  /// post-connection steps do for an iframe with no `src`, and detaches the windows of
  /// iframes no longer connected. Every mutation that can connect or remove an element calls
  /// this.
  ///
  /// https://html.spec.whatwg.org/multipage/iframe-embed-object.html#the-iframe-element:html-element-post-connection-steps
  func updateFrames() {
    let added = childWindows.update(host: host, parent: context.globalObject)
    for element in added {
      shared.invokeMethod("fireFrameLoad", withArguments: [handle(for: element)])
    }
  }

  /// Detaches the window: it has no parent or top, and its iframes' windows are detached too.
  func detach() {
    shared.setValue(true, forProperty: "detached")
    childWindows.detachAll()
  }
}
