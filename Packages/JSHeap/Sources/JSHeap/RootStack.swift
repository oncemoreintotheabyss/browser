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

/// The root stack as the interpreter's register file. A frame is a window of
/// it: the interpreter pushes registers when a call begins, addresses them
/// by absolute position, and truncates when the call returns. Root scopes
/// opened above the top frame stay compatible, since both are heights.
extension JSHeap {
  /// How many values are on the root stack: the top of the register file.
  @inlinable public var registerCount: Int { rootStack.count }

  /// Grows the register file by `count` registers, each undefined.
  @inlinable public mutating func pushRegisters(_ count: Int) {
    rootStack.append(contentsOf: repeatElement(JSValue.undefined, count: count))
  }

  /// Shrinks the register file to `count` registers.
  @inlinable public mutating func truncateRegisters(to count: Int) {
    rootStack.removeSubrange(count...)
  }

  @inlinable public subscript(register position: Int) -> JSValue {
    get { rootStack[position] }
    set { rootStack[position] = newValue }
  }
}
