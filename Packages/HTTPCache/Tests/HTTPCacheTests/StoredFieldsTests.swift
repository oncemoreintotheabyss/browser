import Fetch
import Testing

@testable import HTTPCache

/// RFC 9111 section 3.1: the cache stores a response's header fields, `Set-Cookie` among
/// them, though Fetch's filtered response keeps a page from seeing it (cache-tests'
/// `headers-store-Set-Cookie` is an upstream erratum for that reason).
@Suite struct StoredFieldsTests {
  @Test(arguments: ["Set-Cookie", "Set-Cookie2"])
  func aCookieFieldIsStored(name: String) async throws {
    let store = MemoryCacheStore()
    let setup = PrivateCacheTests.Setup(store: store) { _, number in
      TestOrigin.ok([("Cache-Control", "max-age=100"), (name, "a=c")], number: number)
    }
    _ = try await setup.body()
    let request = Request.navigation(to: PrivateCacheTests.url)
    let key = PrivateCache.primaryKey(PrivateCacheTests.url, for: request)
    let entry = try #require(await store.entries(for: key).first)
    #expect(entry.headerList.get(name) == "a=c")
  }
}
