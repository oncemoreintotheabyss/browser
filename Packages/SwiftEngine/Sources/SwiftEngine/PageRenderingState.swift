/// What a page knows about rendering its document again for a new
/// viewport: at most one render is under way at a time, and when it ends,
/// the latest viewport is rendered if it is not the one just shown.
struct PageRenderingState {
  /// Counts committed documents, so a render of a document that has since
  /// been replaced is dropped.
  var documentCount = 0

  /// Counts the prepared documents the page has had: one for each committed document, and one
  /// more when a document's late stylesheets land, so a render begun before they did is
  /// dropped.
  var preparationCount = 0

  /// The viewport of what is on screen.
  var shownViewport: Viewport?

  var isRendering = false

  /// The scroll owed to a document committed before there was a viewport
  /// to render it for: whether it restores the entry's position (see
  /// `scrollShownDocument(restoring:)`), or nil when nothing is owed.
  var deferredScrollRestores: Bool?

  /// Where the shown document was first scrolled, when it was not to a
  /// restored position (see `scrollToStartAgain()`).
  var startingScrollPosition: Double?

  /// Counts what has been shown, so the content view redraws only when this
  /// changes.
  var shownCount = 0
}
