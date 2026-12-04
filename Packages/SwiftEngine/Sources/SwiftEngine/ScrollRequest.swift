/// A page asking its content view to scroll: to a restored position, to a
/// fragment's target, or by a key.
struct ScrollRequest: Equatable {
  /// The vertical scroll position, in CSS pixels, already limited to how
  /// far the page scrolls.
  let position: Double

  /// Tells this request apart from an earlier one to the same position, so
  /// the view scrolls again even if it has been scrolled away since.
  let number: Int
}
