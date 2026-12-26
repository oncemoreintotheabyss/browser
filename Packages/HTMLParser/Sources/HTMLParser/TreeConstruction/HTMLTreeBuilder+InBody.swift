extension HTMLTreeBuilder {
  /// https://html.spec.whatwg.org/multipage/parsing.html#parsing-main-inbody
  mutating func processInBody(_ token: TreeToken) {
    switch token {
    case .character(let scalar):
      processInBodyCharacter(scalar)
    case .comment(let data):
      insertComment(data)
    case .doctype:
      parseError()
    case .endOfFile:
      processInBodyEndOfFile()
    case .endTag(let name):
      processInBodyEndTag(name, token: token)
    case .processingInstruction(let target, let data):
      insertProcessingInstruction(target: target, data: data)
    case .startTag(let tag):
      processInBodyStartTag(tag, token: token)
    }
  }

  private mutating func processInBodyCharacter(_ scalar: Unicode.Scalar) {
    if scalar == "\0" {
      parseError()
      return
    }
    reconstructActiveFormattingElements()
    insertCharacter(scalar)
    if !scalar.isTreeConstructionWhitespace {
      isFramesetOK = false
    }
  }

  private mutating func processInBodyEndOfFile() {
    if !templateModes.isEmpty {
      processInTemplate(.endOfFile)
      return
    }
    reportElementsLeftOpenAtEndOfBody()
    stopParsing()
  }

  /// The check `</body>`, `</html>`, and the end of the file share: anything still open that
  /// an end tag would not have been implied for is a parse error.
  mutating func reportElementsLeftOpenAtEndOfBody() {
    let isAllowed = openElements.allSatisfy {
      $0.isHTML(oneOf: ElementNames.allowedOpenAtEndOfBody)
    }
    if !isAllowed {
      parseError()
    }
  }

  /// The "any other end tag" entry of the "in body" insertion mode.
  mutating func processAnyOtherEndTagInBody(_ name: String) {
    for element in openElements.reversed() {
      if element.isHTML(name) {
        generateImpliedEndTags(except: name)
        if currentNode?.id != element.id {
          parseError()
        }
        popUntilPopped(element.id)
        return
      }
      if element.isSpecial {
        parseError()
        return
      }
    }
  }

  /// Adds the attributes of a repeated `<html>` or `<body>` start tag that the element at
  /// `index` on the stack of open elements does not have yet.
  mutating func addMissingAttributes(of tag: StartTag, toElementAt index: Int) {
    let element = openElements[index]
    let allowed = sanitized(
      tag.treeAttributes,
      onElementNamed: element.localName,
      namespace: element.namespace
    )
    let missing = allowed.filter { attribute in
      !element.attributes.contains { $0.localName == attribute.localName }
    }
    if missing.isEmpty { return }
    openElements[index].attributes += missing
    // The root of a fragment is not an element the consumer has.
    if element.id == .document { return }
    emit(.addAttributes(missing, element: element.id))
  }
}
