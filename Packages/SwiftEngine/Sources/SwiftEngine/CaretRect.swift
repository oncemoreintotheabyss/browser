/// Where a caret goes on the page: its left edge and the line it is on, in
/// the page's coordinates. A selection handle sits on one.
struct CaretRect: Sendable, Equatable {
  let left: Double
  let top: Double
  let height: Double
}
