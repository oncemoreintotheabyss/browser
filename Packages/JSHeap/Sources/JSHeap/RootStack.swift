/// A position on the heap's root stack.
public struct Root: Hashable, Sendable {
  let position: Int
}

/// The height of the root stack when a scope began. Closing the scope pops
/// every root pushed since.
public struct RootScope: Sendable {
  let base: Int
}

/// The root stack: one array of values that the collector always marks. The
/// interpreter's register file lives here (a frame is a window of it), and so
/// do the values native code must keep across a call into scripts, pushed in
/// a scope above the current frame.
///
/// Collection happens only at safepoints, so native code that allocates but
/// does not call into scripts needs none of this.
extension JSHeap {
  public mutating func openRootScope() -> RootScope {
    RootScope(base: rootStack.count)
  }

  /// Pops every root pushed since `scope` opened. Scopes close in the reverse
  /// of the order they opened.
  public mutating func closeRootScope(_ scope: RootScope) {
    precondition(scope.base <= rootStack.count, "Root scopes closed out of order")
    rootStack.removeSubrange(scope.base...)
  }

  /// Pushes `value` onto the root stack, so it survives collections until
  /// the enclosing scope closes.
  public mutating func root(_ value: JSValue) -> Root {
    rootStack.append(value)
    return Root(position: rootStack.count - 1)
  }

  public subscript(root: Root) -> JSValue {
    get { rootStack[root.position] }
    set { rootStack[root.position] = newValue }
  }
}
