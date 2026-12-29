extension ScriptCookieStore {
  /// "Process cookie changes" for this global: of `changes`, those its creation URL observes
  /// (the cookies a non-HTTP retrieval for it would get), as the lists of the `change` event
  /// to fire at its `cookieStore`; nil when it observes none, and no event fires.
  ///
  /// https://cookiestore.spec.whatwg.org/#process-cookie-changes
  public func changeLists(for changes: [CookieChange]) -> CookieChangeLists? {
    let retrieval = CookieRetrieval(publicSuffixList: .bundled)
    let observed = changes.filter { retrieval.retrieves($0.cookie, for: request(url)) }
    guard !observed.isEmpty else { return nil }

    var lists = CookieChangeLists(changed: [], deleted: [])
    for change in observed {
      let name = Self.utf8Decoded(change.cookie.name)
      switch change.kind {
      case .changed:
        lists.changed.append(
          CookieListItem(name: name, value: Self.utf8Decoded(change.cookie.value)))
      case .deleted:
        lists.deleted.append(name)
      }
    }
    return lists
  }
}
