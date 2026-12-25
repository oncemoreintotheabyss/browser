/// An `<overflow-position>`: what an alignment does when the content is
/// larger than its container. `safe` falls back to `start` rather than let
/// the content overflow where it cannot be scrolled to; `unsafe` keeps the
/// alignment whatever happens. An alignment without one is nil, which
/// behaves as `unsafe` except where the specification says otherwise.
/// Each raw value is the CSS keyword.
///
/// [CSS Box Alignment 3, section 4.4](https://drafts.csswg.org/css-align-3/#overflow-values)
public enum OverflowAlignment: String, Sendable, Hashable, Codable, CaseIterable {
  case safe
  case unsafe
}
