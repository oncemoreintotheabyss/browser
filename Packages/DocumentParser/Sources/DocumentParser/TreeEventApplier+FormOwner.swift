import DOM
import HTMLParser

/// Form owner association while parsing: the DOM's side of step 29 of "create an element for
/// the token".
///
/// https://html.spec.whatwg.org/multipage/parsing.html#create-an-element-for-the-token
extension TreeEventApplier {
  /// The form-associated elements, other than form-associated custom elements, which do not
  /// exist yet.
  ///
  /// https://html.spec.whatwg.org/multipage/forms.html#form-associated-element
  static let formAssociatedNames: Set<String> = [
    "button",
    "fieldset",
    "img",
    "input",
    "object",
    "output",
    "select",
    "textarea",
  ]

  /// The listed elements: every form-associated element except `img`.
  ///
  /// https://html.spec.whatwg.org/multipage/forms.html#category-listed
  static let listedNames: Set<String> = [
    "button",
    "fieldset",
    "input",
    "object",
    "output",
    "select",
    "textarea",
  ]

  /// The parser offered `form` as the owner of the new `element`: its form element pointer
  /// was set, it was not parsing template contents, and this is not fragment parsing. The
  /// element takes it if it is form-associated and is not a listed element with a `form`
  /// attribute. The last condition, that the intended parent is in the same tree as the form,
  /// waits for the insertion.
  mutating func offerFormOwner(
    _ form: NodeID,
    to element: NodeID,
    _ description: HTMLElementDescription
  ) {
    guard description.namespace == .html else { return }
    guard Self.formAssociatedNames.contains(description.localName) else { return }
    let hasFormAttribute = description.attributes.contains {
      $0.namespace == nil && $0.localName == "form"
    }
    if Self.listedNames.contains(description.localName), hasFormAttribute { return }
    pendingFormOwners[element] = form
  }

  /// The element went into `parent`, which is where the parser intended it. Associate it with
  /// the form it was offered when both are in the same tree.
  mutating func associatePendingFormOwner(
    of element: NodeID,
    insertedInto parent: NodeID,
    in tree: inout DocumentTree
  ) {
    guard let form = pendingFormOwners.removeValue(forKey: element) else { return }
    guard tree.dom.root(of: parent) == tree.dom.root(of: form) else { return }
    tree.formOwnerByElement[element] = form
  }
}
