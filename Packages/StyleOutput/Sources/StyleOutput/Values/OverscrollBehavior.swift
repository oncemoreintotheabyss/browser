/// The computed value of `overscroll-behavior-x` and `overscroll-behavior-y`:
/// what a scroll container does when scrolled past its edge. Each raw value
/// is the CSS keyword, which is also the JSON form. Nothing scrolls past an
/// edge yet.
///
/// [CSS Overscroll Behavior 2](https://drafts.csswg.org/css-overscroll-2/)
public enum OverscrollBehavior: String, Sendable, Hashable, Codable, CaseIterable {
  case auto
  case chain
  case contain
  case none
}
