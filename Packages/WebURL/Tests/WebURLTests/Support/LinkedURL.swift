import FormEncoding
import WebURL

/// The URL Standard's `URL` object and its query object, kept in step the
/// way the JavaScript bindings keep them: setting `href` or `search` reparses
/// the query object's list, and changing the list runs its update steps,
/// which are the `search` setter given the list's serialization.
///
/// https://url.spec.whatwg.org/#concept-urlsearchparams-update
struct LinkedURL {
  private(set) var url: WebURL
  private(set) var searchParams: URLSearchParams

  init?(_ input: String) {
    guard let url = WebURL(input) else { return nil }
    self.url = url
    searchParams = Self.parse(url.query)
  }

  /// The `href` setter. Returns false where it would throw, leaving the URL
  /// as it was.
  mutating func setHref(_ href: String) -> Bool {
    guard let replacement = WebURL(href) else { return false }
    url = replacement
    searchParams = Self.parse(url.query)
    return true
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

  /// The query parsed as `application/x-www-form-urlencoded`.
  /// `URLSearchParams(_:)` drops one leading `?`, so one is put in front to
  /// keep a query that itself starts with `?`.
  private static func parse(_ query: String?) -> URLSearchParams {
    URLSearchParams("?" + (query ?? ""))
  }
}
