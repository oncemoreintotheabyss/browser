/// A storage design under comparison.
///
/// Each candidate does the same jobs with the same observable results, so the
/// harness can check that they agree before it trusts their timings.
protocol Candidate {
  static var title: String { get }
  static var bytesPerNode: Int { get }

  init()

  /// What the HTML tree builder does: many appends in document order.
  mutating func build(_ workload: Workload)

  /// What selector matching does for a type selector: visit every node in tree
  /// order and compare element names.
  func countElements(named name: UInt32) -> Int

  /// What selector matching does for a class selector: visit every node in tree
  /// order and read per-element data that is not part of the tree links.
  func countElements(withClassName className: UInt32) -> Int

  /// What layout does while looking for containing blocks, and what `contains`
  /// and `compareDocumentPosition` do: follow parent links to the root.
  func sumOfDepths() -> Int

  /// What scripts do: detach the first child of every matching element and
  /// append it again as the last child. Returns how many children moved.
  mutating func rotateChildren(ofElementsNamed name: UInt32) -> Int
}
