/// The RegularExpressionModifiers of `(?ims-ims: ... )` (22.2.2.7.4 UpdateModifiers). A plain
/// `(?: ... )` has none.
public struct JSRegExpModifiers: Sendable, Hashable {
  /// Flags turned on inside the group: only `.ignoreCase`, `.multiline`, and `.dotAll`.
  public var added: JSRegExpFlags

  /// Flags turned off inside the group.
  public var removed: JSRegExpFlags

  public init(added: JSRegExpFlags = [], removed: JSRegExpFlags = []) {
    self.added = added
    self.removed = removed
  }

  /// No modifiers: a plain non-capturing group.
  public static let none = JSRegExpModifiers()

  /// The flags in effect inside the group, given those outside it.
  public func applied(to flags: JSRegExpFlags) -> JSRegExpFlags {
    flags.union(added).subtracting(removed)
  }
}
