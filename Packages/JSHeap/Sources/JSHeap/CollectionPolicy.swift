/// When `collectGarbageIfDue()` collects.
public struct CollectionPolicy: Sendable {
  /// A collection is due once this many cells have been allocated since the
  /// last one, or as many as survived the last one, whichever is more. So the
  /// heap grows to about twice its live size between collections.
  public var minimumAllocationsBetweenCollections: Int

  /// Stress mode, for tests: every safepoint collects, and swept rows are
  /// never reused, so a value that outlived its cell keeps naming a dead row
  /// and traps on access in debug builds.
  public var collectsAtEverySafepoint: Bool

  public init(minimumAllocationsBetweenCollections: Int, collectsAtEverySafepoint: Bool) {
    self.minimumAllocationsBetweenCollections = minimumAllocationsBetweenCollections
    self.collectsAtEverySafepoint = collectsAtEverySafepoint
  }

  public static let standard = Self(
    minimumAllocationsBetweenCollections: 100_000,
    collectsAtEverySafepoint: false
  )

  public static let stress = Self(
    minimumAllocationsBetweenCollections: 0,
    collectsAtEverySafepoint: true
  )
}
