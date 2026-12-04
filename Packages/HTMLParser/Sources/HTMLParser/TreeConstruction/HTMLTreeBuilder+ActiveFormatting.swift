/// An entry in the list of active formatting elements: a formatting element, which carries
/// the token it was created for as its name and attributes, or a marker.
enum FormattingEntry: Sendable {
  case element(OpenElement)
  case marker
}

// The list of active formatting elements
// (https://html.spec.whatwg.org/multipage/parsing.html#the-list-of-active-formatting-elements).
extension HTMLTreeBuilder {
  func formattingIndex(of id: HTMLNodeID) -> Int? {
    activeFormattingElements.lastIndex { entry in
      if case .element(let element) = entry { element.id == id } else { false }
    }
  }

  /// The index of the last element called `name` after the last marker, if there is one.
  func formattingIndex(afterLastMarkerOfElementNamed name: String) -> Int? {
    for (index, entry) in activeFormattingElements.enumerated().reversed() {
      guard case .element(let element) = entry else { return nil }
      if element.localName == name { return index }
    }
    return nil
  }

  mutating func insertFormattingMarker() {
    activeFormattingElements.append(.marker)
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#push-onto-the-list-of-active-formatting-elements
  mutating func pushActiveFormattingElement(_ element: OpenElement) {
    // The Noah's Ark clause: at most three alike after the last marker.
    var alike: [Int] = []
    for (index, entry) in activeFormattingElements.enumerated().reversed() {
      guard case .element(let candidate) = entry else { break }
      if Self.areCreatedFromEqualTokens(candidate, element) {
        alike.append(index)
      }
    }
    if alike.count >= 3, let earliest = alike.last {
      activeFormattingElements.remove(at: earliest)
    }
    activeFormattingElements.append(.element(element))
  }

  /// Whether two elements have the same tag name, namespace, and attributes, whatever the
  /// order of the attributes.
  private static func areCreatedFromEqualTokens(_ first: OpenElement, _ second: OpenElement) -> Bool
  {
    first.localName == second.localName
      && first.namespace == second.namespace
      && first.attributes.count == second.attributes.count
      && first.attributes.allSatisfy(second.attributes.contains)
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#reconstruct-the-active-formatting-elements
  mutating func reconstructActiveFormattingElements() {
    guard let last = activeFormattingElements.last, isAwaitingReconstruction(last) else { return }
    // Rewind to the entry after the last marker or open element.
    var index = activeFormattingElements.count - 1
    while index > 0 && isAwaitingReconstruction(activeFormattingElements[index - 1]) {
      index -= 1
    }
    // Advance and create.
    while index < activeFormattingElements.count {
      if case .element(let entry) = activeFormattingElements[index] {
        let element = insertElement(
          namespace: .html,
          localName: entry.localName,
          attributes: entry.attributes
        )
        activeFormattingElements[index] = .element(element)
      }
      index += 1
    }
  }

  /// Whether `entry` is an element that is no longer on the stack of open elements.
  private func isAwaitingReconstruction(_ entry: FormattingEntry) -> Bool {
    guard case .element(let element) = entry else { return false }
    return stackIndex(of: element.id) == nil
  }

  /// "Clear the list of active formatting elements up to the last marker", in the same
  /// section of the specification as the list.
  mutating func clearActiveFormattingElementsToLastMarker() {
    while let entry = activeFormattingElements.popLast() {
      if case .marker = entry { return }
    }
  }
}
