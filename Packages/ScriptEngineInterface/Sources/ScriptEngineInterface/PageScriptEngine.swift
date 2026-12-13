/// A JavaScript engine, as the rendering engine sees it.
///
/// The renderer reaches script only through this protocol and ``ScriptRealm``, so that
/// JavaScriptCore and the project's own engine are interchangeable underneath it (see
/// "Two seams, not one" in `project/PLAN.md`). Nothing here names a type of either engine.
@MainActor
public protocol PageScriptEngine {
  /// A new realm whose global object is a `Window`, for one document. What scripts write to
  /// the console goes to `console`. Its DOM bindings reach the page through `document`;
  /// without one, `document` is null in the realm.
  func makeWindowRealm(console: @escaping ConsoleSink, document: DocumentHost?) -> any ScriptRealm
}

extension PageScriptEngine {
  /// A new window realm with no document.
  public func makeWindowRealm(console: @escaping ConsoleSink) -> any ScriptRealm {
    makeWindowRealm(console: console, document: nil)
  }
}

/// Where a realm's console messages go.
public typealias ConsoleSink = @MainActor (ConsoleMessage) -> Void
