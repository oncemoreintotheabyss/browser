import DOM

/// Where the page fires the events of the `script` elements it runs itself, the parser's,
/// which the engine never hands it as a ``ScriptElementPreparation``: an engine's bindings
/// conform, and give themselves to the `DocumentHost` they reach the page through as its
/// `scriptElementEvents`.
///
/// https://html.spec.whatwg.org/multipage/scripting.html#execute-the-script-element
@MainActor
public protocol ScriptElementEvents: AnyObject {
  /// Fires an `error` event at `element`, a `script` element of the host's document, in a
  /// task, as "execute the script element" does when the element's result is null: its
  /// fetch failed, or the page's Content Security Policy blocked it.
  func fireError(at element: NodeID)
}
