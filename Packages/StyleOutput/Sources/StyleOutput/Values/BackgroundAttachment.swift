/// One layer's `background-attachment`: what its image is fixed to.
/// `scroll` is the element's box, `fixed` the viewport, and `local` the
/// element's contents, which scroll with it. Each raw value is the CSS
/// keyword, which is also the JSON form. Paint draws every layer as
/// `scroll` yet.
///
/// [CSS Backgrounds 3](https://drafts.csswg.org/css-backgrounds/#background-attachment)
public enum BackgroundAttachment: String, Sendable, Hashable, Codable, CaseIterable {
  case fixed
  case local
  case scroll
}
