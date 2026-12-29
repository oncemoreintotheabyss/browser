/// The computed value of `scroll-initial-target`: whether a box sets its
/// scroll container's initial scroll position. Each raw value is the CSS
/// keyword, which is also the JSON form. Nothing scrolls to it yet.
///
/// [CSS Scroll Snap 2](https://drafts.csswg.org/css-scroll-snap-2/#propdef-scroll-initial-target)
public enum ScrollInitialTarget: String, Sendable, Hashable, Codable, CaseIterable {
  case nearest
  case none
}
