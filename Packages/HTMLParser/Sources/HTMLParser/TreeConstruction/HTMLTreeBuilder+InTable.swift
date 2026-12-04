extension HTMLTreeBuilder {
  /// https://html.spec.whatwg.org/multipage/parsing.html#parsing-main-intable
  mutating func processInTable(_ token: TreeToken) {
    switch token {
    case .character where currentNodeIsHTML(oneOf: ElementNames.tableTextParents):
      pendingTableCharacters.removeAll()
      originalMode = mode
      reprocess(token, in: .inTableText)
    case .comment(let data):
      insertComment(data)
    case .doctype:
      parseError()
    case .endOfFile:
      processInBody(token)
    case .endTag(let name):
      processInTableEndTag(name, token: token)
    case .processingInstruction(let target, let data):
      insertProcessingInstruction(target: target, data: data)
    case .startTag(let tag):
      processInTableStartTag(tag, token: token)
    default:
      processInTableAnythingElse(token)
    }
  }

  private mutating func processInTableStartTag(_ tag: StartTag, token: TreeToken) {
    switch tag.name {
    case "caption":
      clearStackBackToTableContext()
      insertFormattingMarker()
      insertHTMLElement(for: tag)
      mode = .inCaption
    case "col":
      clearStackBackToTableContext()
      insertHTMLElement(named: "colgroup")
      reprocess(token, in: .inColumnGroup)
    case "colgroup":
      clearStackBackToTableContext()
      insertHTMLElement(for: tag)
      mode = .inColumnGroup
    case "form":
      processInTableFormStartTag(tag)
    case "input" where tag.attribute(named: "type")?.lowercasedASCII == "hidden":
      parseError()
      insertHTMLElement(for: tag)
      popCurrentNode()
      acknowledgeSelfClosingFlag()
    case "script", "style", "template":
      processInHead(token)
    case "table":
      parseError()
      if closeTable() {
        process(token, using: mode)
      }
    case "tbody", "tfoot", "thead":
      clearStackBackToTableContext()
      insertHTMLElement(for: tag)
      mode = .inTableBody
    case "td", "th", "tr":
      clearStackBackToTableContext()
      insertHTMLElement(named: "tbody")
      reprocess(token, in: .inTableBody)
    default:
      processInTableAnythingElse(token)
    }
  }

  private mutating func processInTableFormStartTag(_ tag: StartTag) {
    parseError()
    if formElementID != nil && !isParsingTemplateContents { return }
    let form = insertHTMLElement(for: tag)
    if !isParsingTemplateContents {
      formElementID = form.id
    }
    popCurrentNode()
  }

  private mutating func processInTableEndTag(_ name: String, token: TreeToken) {
    switch name {
    case "body", "caption", "col", "colgroup", "html", "tbody", "td", "tfoot", "th", "thead", "tr":
      parseError()
    case "table":
      if !closeTable() {
        parseError()
      }
    case "template":
      processInHead(token)
    default:
      processInTableAnythingElse(token)
    }
  }

  /// Pops up to and including the `table` and resets the insertion mode. Returns `false`,
  /// doing nothing, when there is no `table` in table scope.
  private mutating func closeTable() -> Bool {
    guard hasInScope("table", .table) else { return false }
    popUntilPopped("table")
    resetInsertionModeAppropriately()
    return true
  }

  /// The "anything else" entry: process the token as in the body, with foster parenting.
  private mutating func processInTableAnythingElse(_ token: TreeToken) {
    parseError()
    processInBodyWithFosterParenting(token)
  }

  private mutating func processInBodyWithFosterParenting(_ token: TreeToken) {
    isFosterParentingEnabled = true
    processInBody(token)
    isFosterParentingEnabled = false
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#clear-the-stack-back-to-a-table-context
  private mutating func clearStackBackToTableContext() {
    clearStackBack(to: ElementNames.tableScopeBoundaries)
  }

  /// Pops the current node until it is an HTML element with one of `names`.
  mutating func clearStackBack(to names: Set<String>) {
    while let element = currentNode, !element.isHTML(oneOf: names) {
      popCurrentNode()
    }
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#parsing-main-intabletext
  mutating func processInTableText(_ token: TreeToken) {
    switch token {
    case .character(let scalar) where scalar == "\0":
      parseError()
    case .character(let scalar):
      pendingTableCharacters.append(scalar)
    default:
      insertPendingTableCharacters()
      flushPendingText()
      reprocess(token, in: originalMode)
    }
  }

  private mutating func insertPendingTableCharacters() {
    let characters = pendingTableCharacters
    pendingTableCharacters.removeAll()
    if characters.allSatisfy(\.isTreeConstructionWhitespace) {
      for scalar in characters {
        insertCharacter(scalar)
      }
      return
    }
    parseError()
    for scalar in characters {
      processInBodyWithFosterParenting(.character(scalar))
    }
  }
}
