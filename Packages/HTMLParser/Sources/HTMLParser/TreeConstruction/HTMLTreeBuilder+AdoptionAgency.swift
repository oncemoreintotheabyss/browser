/// What one pass of the adoption agency algorithm's outer loop works on.
private struct AdoptionAgencyPass {
  var formattingElement: OpenElement
  var furthestBlock: OpenElement
  var commonAncestor: OpenElement

  /// Where in the list of active formatting elements the replacement for the formatting
  /// element goes.
  var bookmark: Int

  /// Elements replaced with their children whose redirection waits for the next element
  /// that is not (the specification's pendingRedirects).
  var pendingRedirects: [HTMLNodeID] = []
}

// https://html.spec.whatwg.org/multipage/parsing.html#adoption-agency-algorithm
//
// The step numbers in the comments are the specification's. The steps about aborting a
// fragment parser and about nodes a script moved are left out.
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

  /// Steps 4.3 to 4.11. Returns `nil` when the algorithm is over.
  private mutating func startAdoptionAgencyPass(for subject: String) -> AdoptionAgencyPass? {
    // 4.3, 4.4.
    guard
      let listIndex = formattingIndex(afterLastMarkerOfElementNamed: subject),
      case .element(let formattingElement) = activeFormattingElements[listIndex]
    else {
      processAnyOtherEndTagInBody(subject)
      return nil
    }
    // 4.5.
    guard let stackPosition = stackIndex(of: formattingElement.id) else {
      parseError()
      activeFormattingElements.remove(at: listIndex)
      return nil
    }
    // 4.6.
    guard hasElementInScope(where: { $0.id == formattingElement.id }) else {
      parseError()
      return nil
    }
    // 4.7.
    if currentNode?.id != formattingElement.id {
      parseError()
    }
    // 4.8, 4.9.
    let lowerElements = openElements[(stackPosition + 1)...]
    guard let furthestBlock = lowerElements.first(where: \.isSpecial), stackPosition > 0 else {
      popUntilPopped(formattingElement.id)
      activeFormattingElements.remove(at: listIndex)
      return nil
    }
    // 4.10, 4.11.
    return AdoptionAgencyPass(
      formattingElement: formattingElement,
      furthestBlock: furthestBlock,
      commonAncestor: openElements[stackPosition - 1],
      bookmark: listIndex
    )
  }

  /// Steps 4.12 to 4.19. Returns the last node: the furthest block, or the topmost element
  /// that was recreated above it, or `nil` when the sanitizer keeps neither.
  private mutating func runAdoptionAgencyInnerLoop(_ pass: inout AdoptionAgencyPass)
    -> OpenElement?
  {
    // 4.12 to 4.14.
    var lastNode: OpenElement? = pass.furthestBlock
    let furthestBlockAction = sanitizerAction(for: pass.furthestBlock)
    if furthestBlockAction != .keep { lastNode = nil }
    if furthestBlockAction == .replaceWithChildren {
      pass.pendingRedirects.append(pass.furthestBlock.id)
    }
    var isBookmarkMoved = false
    var innerLoopCounter = 0
    guard var nodeIndex = stackIndex(of: pass.furthestBlock.id) else { return lastNode }
    while nodeIndex > 0 {
      // 4.19.1, 4.19.2. A node removed from the stack leaves the one above it at the index
      // before its own, so stepping back one is right either way.
      innerLoopCounter += 1
      nodeIndex -= 1
      let node = openElements[nodeIndex]
      // 4.19.3.
      if node.id == pass.formattingElement.id { break }
      // 4.19.4.
      var listIndex = formattingIndex(of: node.id)
      if innerLoopCounter > 3, let index = listIndex {
        activeFormattingElements.remove(at: index)
        if index < pass.bookmark { pass.bookmark -= 1 }
        listIndex = nil
      }
      // 4.19.5.
      guard let listIndex else {
        removeFromStack(node.id)
        continue
      }
      // 4.19.6.
      let newNode = createElement(localName: node.localName, attributes: node.attributes)
      activeFormattingElements[listIndex] = .element(newNode)
      openElements[nodeIndex] = newNode
      emit(.closeElement(node.id))
      // 4.19.7.
      if !isBookmarkMoved {
        pass.bookmark = listIndex + 1
        isBookmarkMoved = true
      }
      // 4.19.8 to 4.19.11.
      lastNode = adopt(lastNode, into: newNode, pass: &pass)
    }
    return lastNode
  }

  /// Steps 4.19.8 to 4.19.11: puts the last node into `node`, the element just recreated, as
  /// far as the sanitizer lets it, and returns the new last node.
  private mutating func adopt(
    _ lastNode: OpenElement?,
    into node: OpenElement,
    pass: inout AdoptionAgencyPass
  ) -> OpenElement? {
    let action = sanitizerAction(for: node)
    if action != .replaceWithChildren {
      redirect(pass.pendingRedirects, to: HTMLInsertionPoint(parent: node.id))
      pass.pendingRedirects.removeAll()
    }
    switch action {
    case .keep:
      if let lastNode { move(lastNode.id, to: HTMLInsertionPoint(parent: node.id)) }
      return node
    case .remove:
      if let lastNode { detach(lastNode.id) }
      return nil
    case .replaceWithChildren:
      pass.pendingRedirects.append(node.id)
      return lastNode
    }
  }

  /// Steps 4.20 to 4.36.
  private mutating func finishAdoptionAgencyPass(_ pass: AdoptionAgencyPass, lastNode: OpenElement?)
  {
    // 4.20 to 4.22.
    let target = appropriateInsertionPoint(overrideTarget: pass.commonAncestor)
    redirect(pass.pendingRedirects, to: target)
    // 4.23 to 4.25.
    if let lastNode { move(lastNode.id, to: target) }
    // 4.26.
    let formattingElement = pass.formattingElement
    var newElement = createElement(
      localName: formattingElement.localName,
      attributes: formattingElement.attributes
    )
    // 4.29 to 4.33.
    newElement.parent = placeNewElement(newElement, furthestBlockID: pass.furthestBlock.id)
    // 4.27.
    var bookmark = pass.bookmark
    if let listIndex = formattingIndex(of: formattingElement.id) {
      activeFormattingElements.remove(at: listIndex)
      if listIndex < bookmark { bookmark -= 1 }
    }
    activeFormattingElements.insert(.element(newElement), at: bookmark)
    // 4.28.
    removeFromStack(formattingElement.id)
    guard let furthestBlockIndex = stackIndex(of: pass.furthestBlock.id) else { return }
    openElements.insert(newElement, at: furthestBlockIndex + 1)
    // 4.34 to 4.36.
    redirectElements(below: furthestBlockIndex + 1)
  }

  /// Steps 4.29 to 4.33: moves the furthest block's children into the new element and puts
  /// it where the furthest block's children go, as far as the sanitizer lets it. Returns the
  /// new element's parent.
  private mutating func placeNewElement(
    _ newElement: OpenElement,
    furthestBlockID: HTMLNodeID
  ) -> HTMLNodeID? {
    let location = adjusted(HTMLInsertionPoint(parent: furthestBlockID))
    switch sanitizerAction(for: newElement) {
    case .keep:
      moveChildren(of: furthestBlockID, into: newElement.id)
      emit(.insert(newElement.id, into: location))
      return location.parent
    case .remove:
      moveChildren(of: furthestBlockID, into: newElement.id)
      return nil
    case .replaceWithChildren:
      redirections[newElement.id] = location
      return nil
    }
  }

  /// Steps 4.34 to 4.36: the elements just below the new element on the stack of open elements
  /// that were replaced with their children now have their children go where the new
  /// element's go.
  private mutating func redirectElements(below newElementIndex: Int) {
    let location = adjusted(HTMLInsertionPoint(parent: openElements[newElementIndex].id))
    for element in openElements[(newElementIndex + 1)...] {
      guard redirections[element.id] != nil else { return }
      redirections[element.id] = location
    }
  }

  private mutating func redirect(_ ids: [HTMLNodeID], to location: HTMLInsertionPoint) {
    for id in ids {
      redirections[id] = location
    }
  }

  private mutating func moveChildren(of sourceID: HTMLNodeID, into destinationID: HTMLNodeID) {
    emit(.moveChildren(from: sourceID, into: destinationID))
    for index in openElements.indices where openElements[index].parent == sourceID {
      openElements[index].parent = destinationID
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

  /// Takes the element `id`, which is on the stack of open elements, out of the tree if it is
  /// in it.
  private mutating func detach(_ id: HTMLNodeID) {
    guard let index = stackIndex(of: id), openElements[index].parent != nil else { return }
    emit(.remove(id))
    openElements[index].parent = nil
  }
}
