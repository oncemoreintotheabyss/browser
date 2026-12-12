/// How many cells of each kind are live, and how many collections have run:
/// for memory reporting, developer tools, and benchmarks.
public struct HeapStatistics: Equatable, Sendable {
  public var objects: Int
  public var strings: Int
  public var symbols: Int
  public var bigInts: Int
  public var collections: Int
}

extension JSHeap {
  /// Live cells are those allocated and not yet swept: after a collection,
  /// exactly the reachable ones.
  public var statistics: HeapStatistics {
    HeapStatistics(
      objects: objects.liveCount, strings: strings.liveCount, symbols: symbols.liveCount,
      bigInts: bigInts.arena.liveCount, collections: collectionCount)
  }
}
