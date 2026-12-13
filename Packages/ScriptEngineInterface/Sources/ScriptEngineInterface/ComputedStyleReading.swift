import DOM
import DocumentParser

/// What `getComputedStyle()` reads: an element's style as the page has resolved it.
///
/// The page supplies it, with the style engine it renders with, so that neither the seam
/// nor a script engine depends on one.
///
/// https://drafts.csswg.org/cssom/#dom-window-getcomputedstyle
public protocol ComputedStyleReading {
  /// The resolved value of `property` (a property name such as `background-color`, or a
  /// custom property) for `element`, or for its pseudo-element when `pseudoElement` names
  /// one (`::before`), serialized as `getPropertyValue()` returns it. Empty when the
  /// property is not known.
  ///
  /// https://drafts.csswg.org/cssom/#dom-cssstyledeclaration-getpropertyvalue
  func propertyValue(
    _ property: String, of element: NodeID, pseudoElement: String?, in tree: DocumentTree
  ) -> String
}
