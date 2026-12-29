/// The computed value of `scrollbar-width`: how thick a scroll container's
/// scrollbars are. Each raw value is the CSS keyword, which is also the
/// JSON form. Nothing draws scrollbars from it yet.
///
/// [CSS Scrollbars Styling 1](https://drafts.csswg.org/css-scrollbars-1/#scrollbar-width)
public enum ScrollbarWidth: String, Sendable, Hashable, Codable, CaseIterable {
  case auto
  case none
  case thin
}
