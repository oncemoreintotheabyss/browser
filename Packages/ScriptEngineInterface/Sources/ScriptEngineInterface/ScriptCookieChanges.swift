/// The cookies a window can see that changed together: the lists of the `CookieChangeEvent`
/// its `cookieStore` fires.
///
/// https://cookiestore.spec.whatwg.org/#CookieChangeEvent
public struct ScriptCookieChanges: Sendable, Hashable {
  /// The cookies made or given a new value.
  public var changed: [ScriptCookie]

  /// The names of the cookies removed, whose list items have no value.
  public var deleted: [String]

  public init(changed: [ScriptCookie] = [], deleted: [String] = []) {
    self.changed = changed
    self.deleted = deleted
  }
}
