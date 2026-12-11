import Foundation
import Testing

@testable import HTTPCache

/// How `DiskCacheStore` keeps a body: as one block of bytes, so a large page is read back
/// quickly, rather than as a list of numbers, one per byte.
@Suite struct DiskCacheBodyTests {
  @Test func aBodyIsStoredAsOneBlockOfBytes() async throws {
    let folder = DiskCacheStoreTests.folder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let store = DiskCacheStore(folder: folder)

    await store.put(DiskCacheStoreTests.entry("x", size: 1_000), replacing: [])

    let files = try FileManager.default.contentsOfDirectory(
      at: folder, includingPropertiesForKeys: nil)
    let contents = try Data(contentsOf: try #require(files.first))
    let entries = try PropertyListSerialization.propertyList(from: contents, format: nil)
    let entry = try #require((entries as? [[String: Any]])?.first)
    #expect(entry["body"] is Data)
  }

  @Test func aBodyComesBackAsItWasStored() async {
    let folder = DiskCacheStoreTests.folder()
    defer { try? FileManager.default.removeItem(at: folder) }
    let store = DiskCacheStore(folder: folder)
    var entry = DiskCacheStoreTests.entry("x", size: 0)
    entry.body = Array(0...255) + Array(0...255).reversed()

    await store.put(entry, replacing: [])

    #expect(await store.entries(for: "x") == [entry])
  }
}
