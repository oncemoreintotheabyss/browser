/// What an iframe's window navigates to: the URL its `src` resolves to, or its `srcdoc`
/// markup, whose document's URL is about:srcdoc.
///
/// https://html.spec.whatwg.org/multipage/iframe-embed-object.html#shared-attribute-processing-steps-for-iframe-and-frame-elements
public enum FrameSource: Equatable, Sendable {
  /// A URL, resolved against the iframe's document's base URL.
  case url(String)

  /// The markup of an `srcdoc` attribute.
  case srcdoc(String)
}
