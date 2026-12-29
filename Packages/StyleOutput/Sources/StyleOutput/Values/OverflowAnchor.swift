/// The computed value of `overflow-anchor`: whether a box may be chosen as
/// the scroll anchor of its scroll container. Each raw value is the CSS
/// keyword, which is also the JSON form. Nothing anchors scrolling yet.
///
/// [CSS Scroll Anchoring 1](https://drafts.csswg.org/css-scroll-anchoring-1/#propdef-overflow-anchor)
public enum OverflowAnchor: String, Sendable, Hashable, Codable, CaseIterable {
  case auto
  case none
}
