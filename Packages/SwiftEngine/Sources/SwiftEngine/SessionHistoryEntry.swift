import WebURL

/// One entry of a page's session history: an address, which document showed
/// it, and where that document was scrolled when the entry was left.
///
/// https://html.spec.whatwg.org/multipage/document-sequences.html#session-history-entry
struct SessionHistoryEntry: Equatable {
  var url: WebURL

  /// Which document the entry shows, numbered by the page. Entries made by
  /// fragment navigations share their document, so moving between them
  /// only scrolls.
  var document: Int

  /// The vertical scroll position, in CSS pixels, when the entry was last
  /// left; nil before then. The standard's "scroll position data".
  var scrollPosition: Double?
}
