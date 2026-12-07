import CryptoKit
import Foundation

/// Entries in files under a folder, kept between launches: one property list per primary key,
/// named by the key's SHA-256, holding that key's entries. A file that cannot be read is
/// treated as no entries and replaced. There is no size limit yet; the folder belongs to the
/// store, and deleting it empties the cache.
public actor DiskCacheStore: CacheStore {
  public let folder: URL

  public init(folder: URL) {
    self.folder = folder
  }

  public func entries(for primaryKey: String) -> [CacheEntry] {
    guard let data = try? Data(contentsOf: file(for: primaryKey)),
      let entries = try? PropertyListDecoder().decode([CacheEntry].self, from: data)
    else { return [] }
    return entries.filter { $0.primaryKey == primaryKey }
  }

  public func put(_ entry: CacheEntry, replacing: Set<String>) {
    var entries = entries(for: entry.primaryKey)
    entries.removeAll { replacing.contains($0.id) || $0.id == entry.id }
    entries.append(entry)
    write(entries, for: entry.primaryKey)
  }

  public func removeAll(for primaryKey: String) {
    try? FileManager.default.removeItem(at: file(for: primaryKey))
  }

  private func write(_ entries: [CacheEntry], for primaryKey: String) {
    let encoder = PropertyListEncoder()
    encoder.outputFormat = .binary
    guard let data = try? encoder.encode(entries) else { return }
    try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    try? data.write(to: file(for: primaryKey), options: .atomic)
  }

  private func file(for primaryKey: String) -> URL {
    let digest = SHA256.hash(data: Data(primaryKey.utf8))
    let name = digest.map { String(format: "%02x", $0) }.joined()
    return folder.appending(path: name + ".plist")
  }
}
