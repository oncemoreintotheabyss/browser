import DOM

/// Turns the selector string a script passes to `querySelector()`, `querySelectorAll()`,
/// `matches()`, or `closest()` into something that matches elements.
///
/// The page supplies it, with the selectors engine it styles with, so that neither the seam
/// nor a script engine depends on one.
///
/// https://dom.spec.whatwg.org/#scope-match-a-selectors-string
public protocol SelectorParsing {
  /// The parsed selector list, or ``DOMError/syntax`` when `text` does not parse as one.
  func parseSelectorList(_ text: String) throws(DOMError) -> any ElementSelector
}
