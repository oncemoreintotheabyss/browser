import StyleOutput

/// A place find in page found its text: code units of one text node, and
/// how far down the page the line it starts on is.
struct TextMatch: Sendable, Equatable {
  let node: StyledNodeID
  let range: Range<Int>
  let top: Double
}
