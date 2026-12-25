import CoreGraphics

/// Where a page's document was last scrolled, so that a new view of the
/// page starts there.
///
/// WebKit lays a page out at no size at all for a moment when it gets a new
/// view. A page whose height follows its width, such as one of images, is
/// then too short to stay scrolled, and WebKit takes it to the top.
@MainActor
final class WebKitScrollMemory {
  /// `nil` until the document has been in a view.
  private var offset: CGPoint?
  private var isNewView = false

  /// Called when the page is shown in a new view, before it has a size.
  func viewAppeared() {
    isNewView = true
  }

  /// Takes the place the view reports, in a view of `size`.
  ///
  /// - Returns: Where the view should scroll to instead, or `nil` when it is
  ///   where it should be.
  func scrolled(to newOffset: CGPoint, in size: CGSize) -> CGPoint? {
    guard size.width > 0, size.height > 0 else { return nil }

    if isNewView {
      isNewView = false
      if let offset, offset != newOffset { return offset }
    }
    offset = newOffset
    return nil
  }

  /// Called when another document takes over, which has a place of its own.
  func forget() {
    offset = nil
  }
}
