/// Where a node goes: among the children of `parent`, just before `before`, or as the last
/// child when `before` is `nil`. This is the specification's "insertion location"
/// (https://html.spec.whatwg.org/multipage/parsing.html#insertion-location).
///
/// `before` is only ever set by foster parenting, where it names a `table` element.
public struct HTMLInsertionPoint: Equatable, Sendable {
  public var parent: HTMLNodeID
  public var before: HTMLNodeID?

  public init(parent: HTMLNodeID, before: HTMLNodeID? = nil) {
    self.parent = parent
    self.before = before
  }
}
