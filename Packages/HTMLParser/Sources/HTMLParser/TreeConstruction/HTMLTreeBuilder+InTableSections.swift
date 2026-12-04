// The insertion modes inside a table's caption, column group, and row groups.
extension HTMLTreeBuilder {
  /// https://html.spec.whatwg.org/multipage/parsing.html#parsing-main-incaption
  mutating func processInCaption(_ token: TreeToken) {
    switch token {
    case .endTag(let name):
      processInCaptionEndTag(name, token: token)
    case .startTag(let tag) where ElementNames.tableStructure.contains(tag.name):
      if closeCaption() {
        process(token, using: mode)
      }
    default:
      processInBody(token)
    }
  }

  private mutating func processInCaptionEndTag(_ name: String, token: TreeToken) {
    switch name {
    case "body", "col", "colgroup", "html", "tbody", "td", "tfoot", "th", "thead", "tr":
      parseError()
    case "caption":
      _ = closeCaption()
    case "table":
      if closeCaption() {
        process(token, using: mode)
      }
    default:
      processInBody(token)
    }
  }

  /// Closes the caption and switches to "in table". Returns `false` when there is no caption
  /// in table scope and the token is to be ignored.
  private mutating func closeCaption() -> Bool {
    guard hasInScope("caption", .table) else {
      parseError()
      return false
    }
    generateImpliedEndTags()
    if !currentNodeIsHTML("caption") {
      parseError()
    }
    popUntilPopped("caption")
    clearActiveFormattingElementsToLastMarker()
    mode = .inTable
    return true
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#parsing-main-incolgroup
  mutating func processInColumnGroup(_ token: TreeToken) {
    switch token {
    case .character(let scalar) where scalar.isTreeConstructionWhitespace:
      insertCharacter(scalar)
    case .comment(let data):
      insertComment(data)
    case .doctype:
      parseError()
    case .endOfFile:
      processInBody(token)
    case .endTag(let name) where name == "col":
      parseError()
    case .endTag(let name) where name == "colgroup":
      _ = closeColumnGroup()
    case .endTag(let name) where name == "template":
      processInHead(token)
    case .processingInstruction(let target, let data):
      insertProcessingInstruction(target: target, data: data)
    case .startTag(let tag) where tag.name == "col":
      insertHTMLElement(for: tag)
      popCurrentNode()
      acknowledgeSelfClosingFlag()
    case .startTag(let tag) where tag.name == "html":
      processInBody(token)
    case .startTag(let tag) where tag.name == "template":
      processInHead(token)
    default:
      if closeColumnGroup() {
        process(token, using: mode)
      }
    }
  }

  /// Pops the `colgroup` and switches to "in table". Returns `false` when the current node
  /// is not a `colgroup` and the token is to be ignored.
  private mutating func closeColumnGroup() -> Bool {
    guard currentNodeIsHTML("colgroup") else {
      parseError()
      return false
    }
    popCurrentNode()
    mode = .inTable
    return true
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#parsing-main-intbody
  mutating func processInTableBody(_ token: TreeToken) {
    switch token {
    case .endTag(let name):
      processInTableBodyEndTag(name, token: token)
    case .startTag(let tag):
      processInTableBodyStartTag(tag, token: token)
    default:
      processInTable(token)
    }
  }

  private mutating func processInTableBodyStartTag(_ tag: StartTag, token: TreeToken) {
    switch tag.name {
    case "caption", "col", "colgroup", "tbody", "tfoot", "thead":
      if closeTableBody() {
        process(token, using: mode)
      }
    case "td", "th":
      parseError()
      clearStackBackToTableBodyContext()
      insertHTMLElement(named: "tr")
      reprocess(token, in: .inRow)
    case "tr":
      clearStackBackToTableBodyContext()
      insertHTMLElement(for: tag)
      mode = .inRow
    default:
      processInTable(token)
    }
  }

  private mutating func processInTableBodyEndTag(_ name: String, token: TreeToken) {
    switch name {
    case "body", "caption", "col", "colgroup", "html", "td", "th", "tr":
      parseError()
    case "table":
      if closeTableBody() {
        process(token, using: mode)
      }
    case "tbody", "tfoot", "thead":
      guard hasInScope(name, .table) else {
        parseError()
        return
      }
      clearStackBackToTableBodyContext()
      popCurrentNode()
      mode = .inTable
    default:
      processInTable(token)
    }
  }

  /// Closes the open row group, whichever it is, and switches to "in table". Returns `false`
  /// when there is none in table scope and the token is to be ignored.
  private mutating func closeTableBody() -> Bool {
    guard hasInScope(oneOf: ElementNames.tableSections, .table) else {
      parseError()
      return false
    }
    clearStackBackToTableBodyContext()
    popCurrentNode()
    mode = .inTable
    return true
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#clear-the-stack-back-to-a-table-body-context
  private mutating func clearStackBackToTableBodyContext() {
    clearStackBack(to: ["html", "tbody", "template", "tfoot", "thead"])
  }
}
