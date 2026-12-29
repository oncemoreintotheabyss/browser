/// The computed value of `overscroll-container-type`. Each raw value is the
/// CSS keyword, which is also the JSON form. Nothing scrolls past an edge
/// yet.
///
/// [CSS Overscroll Behavior 2](https://drafts.csswg.org/css-overscroll-2/)
public enum OverscrollContainerType: String, Sendable, Hashable, Codable, CaseIterable {
  case auto
  case none
  case overlay
  case push
}
