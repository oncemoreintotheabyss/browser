import CryptoKit
import Foundation

/// Entries in files under a folder, kept between launches: one property list per primary key,
/// named by the key's SHA-256, holding that key's entries. A file that cannot be read is
/// treated as no entries and replaced. Past `capacity` bytes of files, the files stored
/// longest ago go first, counting what was in the folder when the store started; the folder
/// belongs to the store, and deleting it empties the cache.
public actor DiskCacheStore: CacheStore {
  public let folder: URL
  public let capacity: Int
  /// Each file's size and the order it was stored in, read from the folder when first needed.
  private var files: [URL: StoredFile]?
  private var nextOrder = 0

  private struct StoredFile {
    var size: Int
    /// Higher is more recent: files found in the folder by modification date, then each write.
    var order: Int
  }

  public init(folder: URL, capacity: Int = 256 * 1024 * 1024) {
    self.folder = folder
    self.capacity = capacity
  }

  /// The bytes the store's files take.
  public var size: Int { index().values.reduce(0) { $0 + $1.size } }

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
    let file = file(for: primaryKey)
    try? FileManager.default.removeItem(at: file)
    var files = index()
    files[file] = nil
    self.files = files
  }

  private func write(_ entries: [CacheEntry], for primaryKey: String) {
    let encoder = PropertyListEncoder()
    encoder.outputFormat = .binary
    guard let data = try? encoder.encode(entries) else { return }
    try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let file = file(for: primaryKey)
    guard (try? data.write(to: file, options: .atomic)) != nil else { return }
    var files = index()
    files[file] = StoredFile(size: data.count, order: nextOrder)
    nextOrder += 1
    self.files = files
    evict(keeping: file)
  }

  /// Removes the files stored longest ago until the rest fit, never the one just written.
  private func evict(keeping newest: URL) {
    var files = index()
    var total = files.values.reduce(0) { $0 + $1.size }
    let oldestFirst = files.sorted { $0.value.order < $1.value.order }.map(\.key)
    for file in oldestFirst where total > capacity && file != newest {
      try? FileManager.default.removeItem(at: file)
      total -= files[file]?.size ?? 0
      files[file] = nil
    }
    self.files = files
  }

  /// The files in the folder, read once.
  private func index() -> [URL: StoredFile] {
    if let files { return files }
    let keys: [URLResourceKey] = [.fileSizeKey, .contentModificationDateKey]
    let urls =
      (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: keys))
      ?? []
    let existing = urls.filter { $0.pathExtension == "plist" }.map { url in
      let values = try? url.resourceValues(forKeys: Set(keys))
      return (url: url.standardizedFileURL, values: values)
    }
    .sorted {
      ($0.values?.contentModificationDate ?? .distantPast)
        < ($1.values?.contentModificationDate ?? .distantPast)
    }
    var found: [URL: StoredFile] = [:]
    for (order, file) in existing.enumerated() {
      found[file.url] = StoredFile(size: file.values?.fileSize ?? 0, order: order)
    }
    nextOrder = existing.count
    files = found
    return found
  }

  private func file(for primaryKey: String) -> URL {
    let digest = SHA256.hash(data: Data(primaryKey.utf8))
    let name = digest.map { String(format: "%02x", $0) }.joined()
    return folder.appending(path: name + ".plist").standardizedFileURL
  }
}
