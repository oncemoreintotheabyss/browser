/// Entries in memory, gone when the store is. Past `capacity` bytes, the entries stored
/// longest ago go first.
public actor MemoryCacheStore: CacheStore {
  public let capacity: Int
  private var entriesByKey: [String: [CacheEntry]] = [:]
  /// Primary keys, least recently stored first.
  private var order: [String] = []
  private var size = 0

  public init(capacity: Int = 64 * 1024 * 1024) {
    self.capacity = capacity
  }

  public func entries(for primaryKey: String) -> [CacheEntry] {
    entriesByKey[primaryKey] ?? []
  }

  public func put(_ entry: CacheEntry, replacing: Set<String>) {
    var entries = entriesByKey[entry.primaryKey] ?? []
    let removed = entries.filter { replacing.contains($0.id) || $0.id == entry.id }
    entries.removeAll { replacing.contains($0.id) || $0.id == entry.id }
    size -= removed.reduce(0) { $0 + $1.size }
    entries.append(entry)
    size += entry.size
    entriesByKey[entry.primaryKey] = entries
    order.removeAll { $0 == entry.primaryKey }
    order.append(entry.primaryKey)
    evict(keeping: entry.primaryKey)
  }

  public func removeAll(for primaryKey: String) {
    size -= (entriesByKey[primaryKey] ?? []).reduce(0) { $0 + $1.size }
    entriesByKey[primaryKey] = nil
    order.removeAll { $0 == primaryKey }
  }

  private func evict(keeping newest: String) {
    while size > capacity, let oldest = order.first, oldest != newest {
      removeAll(for: oldest)
    }
  }
}
