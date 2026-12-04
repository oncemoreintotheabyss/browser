/// Where a cache keeps its entries: `MemoryCacheStore` or `DiskCacheStore`. Entries are found
/// by their primary key; a key may have several, one per `Vary` selection.
public protocol CacheStore: Sendable {
  /// The entries stored under `primaryKey`, newest last.
  func entries(for primaryKey: String) async -> [CacheEntry]

  /// Stores `entry`, replacing the entries under its primary key whose ids are in `replacing`
  /// and any with its own id.
  func put(_ entry: CacheEntry, replacing: Set<String>) async

  /// Removes every entry under `primaryKey`.
  func removeAll(for primaryKey: String) async
}
