/// What a complex selector's subject must have, read off its rightmost
/// compound selector: the fast-reject data for bucketing style rules.
///
/// An element can only match the selector if it has all of this, so a
/// stylesheet can file each rule under one of these (its ID, else a class,
/// else its local name, else a catch-all) and, for an element, look only
/// in the buckets of that element's own ID, classes, and name. It is a
/// necessary condition, never a sufficient one: match the selector to
/// know.
///
/// Requirements inside `:is()`, `:where()`, and the like are not looked
/// at, so a selector whose subject is only such a pseudo-class has an empty
/// key and belongs in the catch-all.
///
/// Case: in a quirks mode document IDs and classes match without regard to
/// ASCII case, and for an HTML element in an HTML document the local name
/// matches in lowercase. Key the buckets accordingly: fold IDs and classes
/// in quirks mode, and file a name under
/// ``SelectorName/asciiLowercaseName`` unless the stylesheet can apply to
/// documents that are not HTML.
public struct SelectorBucketKey: Sendable, Hashable {
  /// The first ID selector's name.
  public var id: String?

  /// The names of the class selectors, in order.
  public var classes: [String]

  /// The type selector's local name. `nil` when there is no type selector
  /// or it is the universal selector.
  public var localName: SelectorName?

  public init(id: String? = nil, classes: [String] = [], localName: SelectorName? = nil) {
    self.id = id
    self.classes = classes
    self.localName = localName
  }

  /// Whether the selector requires nothing that can be bucketed on.
  public var isEmpty: Bool {
    id == nil && classes.isEmpty && localName == nil
  }
}

extension ComplexSelector {
  /// What an element must have to be this selector's subject. For a
  /// selector with a pseudo-element, that is its originating element.
  public var bucketKey: SelectorBucketKey {
    let subject = compounds[compounds.count - 1]
    var key = SelectorBucketKey(localName: subject.typeSelector?.localName)
    for selector in subject.subclassSelectors {
      switch selector {
      case .class(let name): key.classes.append(name)
      case .id(let name): key.id = key.id ?? name
      default: break
      }
    }
    return key
  }
}
