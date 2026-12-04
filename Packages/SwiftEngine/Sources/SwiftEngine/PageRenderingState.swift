/// What a page knows about rendering its document again for a new
/// viewport: at most one render is under way at a time, and when it ends,
/// the latest viewport is rendered if it is not the one just shown.
struct PageRenderingState {
  /// Counts committed documents, so a render of a document that has since
  /// been replaced is dropped.
  var documentCount = 0

  /// The viewport of what is on screen.
  var shownViewport: Viewport?

  var isRendering = false

  /// Counts what has been shown, so the content view redraws only when this
  /// changes.
  var shownCount = 0
}
