/// What a `CookieChangeEvent` carries: the cookies changed, with their values, and the names
/// of those deleted, whose items have no value.
///
/// https://cookiestore.spec.whatwg.org/#prepare-lists
public struct CookieChangeLists: Equatable, Sendable {
  public var changed: [CookieListItem]
  public var deleted: [String]

  public init(changed: [CookieListItem], deleted: [String]) {
    self.changed = changed
    self.deleted = deleted
  }
}
