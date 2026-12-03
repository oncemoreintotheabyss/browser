/// The start or end tag token being built, and its current attribute.
struct TagBuilder: Sendable {
  var isEndTag = false
  var name = ""
  var isSelfClosing = false
  private(set) var attributes: [HTMLAttribute] = []

  var attributeName = ""
  var attributeValue = ""
  private var hasCurrentAttribute = false
  private var isCurrentAttributeDuplicate = false

  init(isEndTag: Bool = false) {
    self.isEndTag = isEndTag
  }

  /// Starts a new attribute with an empty name and value.
  mutating func startAttribute() {
    finishAttribute()
    hasCurrentAttribute = true
  }

  /// Called when the attribute's name is complete. Returns `true` when the tag already has an
  /// attribute with that name; the current attribute is then dropped when it is finished,
  /// though it stays the current attribute until then.
  mutating func closeAttributeName() -> Bool {
    isCurrentAttributeDuplicate = attributes.contains { $0.name == attributeName }
    return isCurrentAttributeDuplicate
  }

  /// Adds the current attribute, if there is one, to the tag.
  mutating func finishAttribute() {
    if hasCurrentAttribute && !isCurrentAttributeDuplicate {
      attributes.append(HTMLAttribute(name: attributeName, value: attributeValue))
    }
    attributeName = ""
    attributeValue = ""
    hasCurrentAttribute = false
    isCurrentAttributeDuplicate = false
  }
}
