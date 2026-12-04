/// A use of a name: an `identifier` that is evaluated as a reference, or a `privateName` in `a.#b`
/// or `#b in a`.
public struct JSReference: Sendable, Hashable {
  /// The `identifier` or `privateName` node.
  public var node: JSNodeID

  /// The innermost scope the reference is in. For a `privateName`, the innermost `class` scope whose
  /// private names it can see (a class's heritage sees only the enclosing class's).
  public var scope: JSScopeID

  /// Whether the reference reads, assigns, or both (`a += 1`, `a++`).
  public var access: JSReferenceAccess

  /// The binding the name resolves to, or nil if no enclosing scope declares it: a global, or a
  /// property of the global object.
  public var binding: JSBindingID?

  /// Whether the binding may be different at run time: a `with` object, or a `var` that a sloppy
  /// mode direct `eval` declares, may come between the reference and `binding`.
  public var isDynamic: Bool

  /// Creates a reference.
  public init(
    node: JSNodeID, scope: JSScopeID, access: JSReferenceAccess, binding: JSBindingID?,
    isDynamic: Bool
  ) {
    self.node = node
    self.scope = scope
    self.access = access
    self.binding = binding
    self.isDynamic = isDynamic
  }
}

/// What a reference does with its binding.
public enum JSReferenceAccess: String, Sendable, CaseIterable {
  case read
  case readWrite
  case write

  var bindingFlags: JSBindingFlags {
    switch self {
    case .read: .read
    case .readWrite: [.read, .written]
    case .write: .written
    }
  }
}
