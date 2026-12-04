/// Where a store keeps its Known HSTS Hosts, by host. Synchronous, so `HSTSPolicy` can read and
/// write in one step inside a store's actor.
protocol HSTSTable {
  func entry(forHost host: String) throws -> HSTSEntry?
  func store(_ entry: HSTSEntry) throws
  func remove(host: String) throws
  func entries() throws -> [HSTSEntry]
  func removeAll() throws
}

/// A table in a dictionary.
final class InMemoryHSTSTable: HSTSTable {
  private var storage: [String: HSTSEntry] = [:]

  func entry(forHost host: String) -> HSTSEntry? {
    storage[host]
  }

  func store(_ entry: HSTSEntry) {
    storage[entry.host] = entry
  }

  func remove(host: String) {
    storage[host] = nil
  }

  func entries() -> [HSTSEntry] {
    Array(storage.values)
  }

  func removeAll() {
    storage.removeAll()
  }
}
