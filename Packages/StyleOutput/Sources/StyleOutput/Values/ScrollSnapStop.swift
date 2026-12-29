/// The computed value of `scroll-snap-stop`: whether scrolling may pass a
/// box's snap position. Each raw value is the CSS keyword, which is also the
/// JSON form. Nothing snaps yet.
///
/// [CSS Scroll Snap 1](https://drafts.csswg.org/css-scroll-snap-1/#scroll-snap-stop)
public enum ScrollSnapStop: String, Sendable, Hashable, Codable, CaseIterable {
  case always
  case normal
}
