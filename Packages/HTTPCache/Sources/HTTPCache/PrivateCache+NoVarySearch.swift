import Fetch
import WebURL

/// Responses with `No-Vary-Search` are stored under a primary key without the query, which
/// requests for the same URL with any query share, and keep their own URL in the entry. A
/// request looks there when nothing is stored for its exact URL, as the draft's section 7
/// suggests.
///
/// https://httpwg.org/http-extensions/draft-ietf-httpbis-no-vary-search.html#section-7
extension PrivateCache {
  /// The primary key of the responses with `No-Vary-Search` stored for `url`: its URL without
  /// the query, after `no-vary-search` and a space, which neither a partition key nor a URL
  /// can be.
  static func noVarySearchKey(_ url: WebURL, for request: Request, includingCredentials: Bool)
    -> String
  {
    let serialized = serialized(url)
    let base = serialized.prefix { $0 != "?" }
    return primaryKey(
      "no-vary-search \(base)", for: request, includingCredentials: includingCredentials)
  }

  static func noVarySearchKey(_ url: WebURL, for request: Request) -> String {
    noVarySearchKey(url, for: request, includingCredentials: includesCredentials(request))
  }

  /// Whether a stored entry answers `request`: `Vary` matches, and for an entry with
  /// `No-Vary-Search`, the request's URL is equivalent to its own.
  static func selects(_ entry: CacheEntry, _ request: Request) -> Bool {
    guard CachePolicy.matches(entry, request) else { return false }
    guard let url = entry.url else { return true }
    return NoVarySearch(entry.headerList.get("No-Vary-Search"))
      .isEquivalent(url, serialized(request.currentURL))
  }

  /// The newest complete response with `No-Vary-Search` that `request` selects.
  func noVarySearchEntry(for request: Request) async -> CacheEntry? {
    let entries = await store.entries(for: Self.noVarySearchKey(request.currentURL, for: request))
    return entries.last { $0.status != 206 && Self.selects($0, request) }
  }

  /// The entry with `id` stored for the request's URL, under its exact URL or without the
  /// query.
  func entry(withID id: String, for request: Request) async -> CacheEntry? {
    let url = request.currentURL
    for key in [Self.primaryKey(url, for: request), Self.noVarySearchKey(url, for: request)] {
      if let entry = await store.entries(for: key).first(where: { $0.id == id }) { return entry }
    }
    return nil
  }

  /// Where a new complete response to `request` is stored: under its URL without the query,
  /// with the URL kept, when it has a `No-Vary-Search` that is not the default.
  static func place(_ entry: inout CacheEntry, for request: Request) {
    guard entry.status != 206, !NoVarySearch(entry.headerList.get("No-Vary-Search")).isDefault
    else { return }
    entry.primaryKey = noVarySearchKey(request.currentURL, for: request)
    entry.url = serialized(request.currentURL)
  }
}
