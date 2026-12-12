import FormEncoding
import WebURL

/// The URL Standard's `URL` object and its query object, kept in step the
/// way the JavaScript bindings keep them: setting `search` reparses the query
/// object's list, and changing the list runs its update steps, which are the
/// `search` setter given the list's serialization.
///
/// A copy of WebURL's `Tests/WebURLTests/Support/LinkedURL.swift`, with a
/// base URL and the iterator the ports need; keep the two in step.
///
/// https://url.spec.whatwg.org/#concept-urlsearchparams-update
struct LinkedURL {
  private(set) var url: WebURL
  private(set) var searchParams: URLSearchParams

  init?(_ input: String, base: String? = nil) {
    let baseURL = base.flatMap { WebURL($0) }
    guard let url = WebURL(input, base: baseURL) else { return nil }
    self.url = url
    searchParams = Self.parse(url.query)
  }

  /// The `search` setter.
  mutating func setSearch(_ search: String) {
    url.attributes.search = search
    searchParams = Self.parse(url.query)
  }

  /// Changes the query object's list, then runs its update steps: an empty
  /// serialization sets the query to null and strips an opaque path's
  /// trailing spaces, as the `search` setter does for the empty string.
  mutating func updateSearchParams(_ change: (inout URLSearchParams) -> Void) {
    change(&searchParams)
    url.attributes.search = searchParams.serialized
  }

  /// A `for...of` loop over the query object, as WebIDL's pair iterator runs
  /// it: each step reads the pair at the next index of the list as it is
  /// then, so a change the body makes shows in the steps after it.
  ///
  /// https://webidl.spec.whatwg.org/#es-iterable
  mutating func forOf(_ body: (inout LinkedURL, URLSearchParams.Pair) -> Void) {
    var index = 0
    while index < searchParams.list.count {
      let pair = searchParams.list[index]
      index += 1
      body(&self, pair)
    }
  }

  /// The query parsed as `application/x-www-form-urlencoded`.
  /// `URLSearchParams(_:)` drops one leading `?`, so one is put in front to
  /// keep a query that itself starts with `?`.
  private static func parse(_ query: String?) -> URLSearchParams {
    URLSearchParams("?" + (query ?? ""))
  }
}
