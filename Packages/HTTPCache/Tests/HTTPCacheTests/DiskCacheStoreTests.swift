import Foundation
import Testing

@testable import HTTPCache

/// `DiskCacheStore`'s size limit: past its capacity, the files stored longest ago go, also
/// those a store found in its folder when it started.
@Suite struct DiskCacheStoreTests {
  static func folder() -> URL {
    FileManager.default.temporaryDirectory.appending(
      path: "DiskCacheStoreTests-\(UUID().uuidString)")
  }

  static func entry(_ key: String, size: Int) -> CacheEntry {
    let now = Date(timeIntervalSince1970: 0)
    return CacheEntry(
      id: UUID().uuidString, primaryKey: key, selectingHeaders: [], status: 200, statusMessage: "",
      headers: [], body: [UInt8](repeating: 1, count: size), requestTime: now, responseTime: now)
  }

  /// The size of one file holding one entry with a 1,000-byte body.
  static func fileSize() async -> Int {
    let folder = folder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let store = DiskCacheStore(folder: folder)
    await store.put(entry("x", size: 1_000), replacing: [])
    return await store.size
  }

  @Test func evictsWhatWasStoredLongestAgo() async throws {
    let folder = Self.folder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let fileSize = await Self.fileSize()
    // Room for two files and a half: the third evicts the first.
    let store = DiskCacheStore(folder: folder, capacity: fileSize * 5 / 2)
    for key in ["a", "b", "c"] {
      await store.put(Self.entry(key, size: 1_000), replacing: [])
    }
    #expect(await store.entries(for: "a").isEmpty)
    #expect(await store.entries(for: "b").count == 1)
    #expect(await store.entries(for: "c").count == 1)
    #expect(await store.size <= fileSize * 5 / 2)
  }

  @Test func keepsAnEntrysURL() async throws {
    let folder = Self.folder()
    defer { try? FileManager.default.removeItem(at: folder) }
    var entry = Self.entry("a", size: 1)
    entry.url = "https://example.com/?a=1"
    await DiskCacheStore(folder: folder).put(entry, replacing: [])
    let read = await DiskCacheStore(folder: folder).entries(for: "a")
    #expect(read.map(\.url) == ["https://example.com/?a=1"])
  }

  @Test func countsWhatIsAlreadyInItsFolder() async throws {
    let folder = Self.folder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let first = DiskCacheStore(folder: folder, capacity: 10_000)
    await first.put(Self.entry("a", size: 1_000), replacing: [])
    await first.put(Self.entry("b", size: 1_000), replacing: [])
    let later = DiskCacheStore(folder: folder, capacity: await Self.fileSize() * 5 / 2)
    await later.put(Self.entry("c", size: 1_000), replacing: [])
    #expect(await later.entries(for: "a").isEmpty)
    #expect(await later.entries(for: "c").count == 1)
  }

  @Test func replacingAndRemovingKeepTheCountRight() async throws {
    let folder = Self.folder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let store = DiskCacheStore(folder: folder, capacity: 100_000)
    await store.put(Self.entry("a", size: 1_000), replacing: [])
    let afterOne = await store.size
    let replacement = Self.entry("a", size: 1_000)
    let existing = await store.entries(for: "a").map(\.id)
    await store.put(replacement, replacing: Set(existing))
    #expect(await store.size == afterOne)
    await store.removeAll(for: "a")
    #expect(await store.size == 0)
  }
}
