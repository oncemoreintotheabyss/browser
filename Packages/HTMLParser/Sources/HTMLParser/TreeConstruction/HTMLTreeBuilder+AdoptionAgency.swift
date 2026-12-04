/// What one pass of the adoption agency algorithm's outer loop works on.
private struct AdoptionAgencyPass {
  var formattingElement: OpenElement
  var furthestBlock: OpenElement
  var commonAncestor: OpenElement

  /// Where in the list of active formatting elements the replacement for the formatting
  /// element goes.
  var bookmark: Int
}

// https://html.spec.whatwg.org/multipage/parsing.html#adoption-agency-algorithm
//
// The step numbers in the comments are the specification's. The steps about the sanitizer
// and about aborting a fragment parser are left out.
extension HTMLTreeBuilder {
  mutating func runAdoptionAgency(for subject: String) {
    // 2.
    if let current = currentNode, current.isHTML(subject), formattingIndex(of: current.id) == nil {
      popCurrentNode()
      return
    }
    // 3, 4.1, 4.2.
    for _ in 0..<8 {
      guard var pass = startAdoptionAgencyPass(for: subject) else { return }
      let lastNode = runAdoptionAgencyInnerLoop(&pass)
      finishAdoptionAgencyPass(pass, lastNode: lastNode)
    }
  }

  /// Steps 4.3 to 4.10. Returns `nil` when the algorithm is over.
  private mutating func startAdoptionAgencyPass(for subject: String) -> AdoptionAgencyPass? {
    // 4.3.
    guard
      let listIndex = formattingIndex(afterLastMarkerOfElementNamed: subject),
      case .element(let formattingElement) = activeFormattingElements[listIndex]
    else {
      processAnyOtherEndTagInBody(subject)
      return nil
    }
    // 4.4.
    guard let stackPosition = stackIndex(of: formattingElement.id) else {
      parseError()
      activeFormattingElements.remove(at: listIndex)
      return nil
    }
    // 4.5.
    guard hasElementInScope(where: { $0.id == formattingElement.id }) else {
      parseError()
      return nil
    }
    // 4.6.
    if currentNode?.id != formattingElement.id {
      parseError()
    }
    // 4.7, 4.8.
    let lowerElements = openElements[(stackPosition + 1)...]
    guard let furthestBlock = lowerElements.first(where: \.isSpecial), stackPosition > 0 else {
      popUntilPopped(formattingElement.id)
      activeFormattingElements.remove(at: listIndex)
      return nil
    }
    // 4.9, 4.10.
    return AdoptionAgencyPass(
      formattingElement: formattingElement,
      furthestBlock: furthestBlock,
      commonAncestor: openElements[stackPosition - 1],
      bookmark: listIndex
    )
  }

  /// Steps 4.11 to 4.18. Returns the last node: the furthest block, or the topmost element
  /// that was recreated above it.
  private mutating func runAdoptionAgencyInnerLoop(_ pass: inout AdoptionAgencyPass) -> OpenElement
  {
    var lastNode = pass.furthestBlock
    var isBookmarkMoved = false
    var innerLoopCounter = 0
    guard var nodeIndex = stackIndex(of: pass.furthestBlock.id) else { return lastNode }
    while nodeIndex > 0 {
      // 4.18.1, 4.18.2. A node removed from the stack leaves the one above it at the index
      // before its own, so stepping back one is right either way.
      innerLoopCounter += 1
      nodeIndex -= 1
      let node = openElements[nodeIndex]
      // 4.18.3.
      if node.id == pass.formattingElement.id { break }
      // 4.18.4.
      var listIndex = formattingIndex(of: node.id)
      if innerLoopCounter > 3, let index = listIndex {
        activeFormattingElements.remove(at: index)
        if index < pass.bookmark { pass.bookmark -= 1 }
        listIndex = nil
      }
      // 4.18.5.
      guard let listIndex else {
        removeFromStack(node.id)
        continue
      }
      // 4.18.6.
      let newNode = createElement(localName: node.localName, attributes: node.attributes)
      activeFormattingElements[listIndex] = .element(newNode)
      openElements[nodeIndex] = newNode
      emit(.closeElement(node.id))
      // 4.18.7.
      if !isBookmarkMoved {
        pass.bookmark = listIndex + 1
        isBookmarkMoved = true
      }
      // 4.18.11.
      move(lastNode.id, to: HTMLInsertionPoint(parent: newNode.id))
      lastNode = newNode
    }
    return lastNode
  }

  /// Steps 4.19 to 4.30.
  private mutating func finishAdoptionAgencyPass(_ pass: AdoptionAgencyPass, lastNode: OpenElement)
  {
    // 4.19 to 4.23.
    move(lastNode.id, to: appropriateInsertionPoint(overrideTarget: pass.commonAncestor))
    // 4.24.
    let formattingElement = pass.formattingElement
    var newElement = createElement(
      localName: formattingElement.localName,
      attributes: formattingElement.attributes
    )
    // 4.30.
    let furthestBlockID = pass.furthestBlock.id
    emit(.moveChildren(from: furthestBlockID, into: newElement.id))
    for index in openElements.indices where openElements[index].parent == furthestBlockID {
      openElements[index].parent = newElement.id
    }
    emit(.insert(newElement.id, into: HTMLInsertionPoint(parent: furthestBlockID)))
    newElement.parent = furthestBlockID
    // 4.25.
    var bookmark = pass.bookmark
    if let listIndex = formattingIndex(of: formattingElement.id) {
      activeFormattingElements.remove(at: listIndex)
      if listIndex < bookmark { bookmark -= 1 }
    }
    activeFormattingElements.insert(.element(newElement), at: bookmark)
    // 4.26.
    removeFromStack(formattingElement.id)
    if let furthestBlockIndex = stackIndex(of: furthestBlockID) {
      openElements.insert(newElement, at: furthestBlockIndex + 1)
    }
  }

  /// Puts the element `id`, which is on the stack of open elements, at `point`, taking it out
  /// of the tree first if it is in it.
  private mutating func move(_ id: HTMLNodeID, to point: HTMLInsertionPoint) {
    guard let index = stackIndex(of: id) else { return }
    if openElements[index].parent != nil {
      emit(.remove(id))
    }
    emit(.insert(id, into: point))
    openElements[index].parent = point.parent
  }
}
