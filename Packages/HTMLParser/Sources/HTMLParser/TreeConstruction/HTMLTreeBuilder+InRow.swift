// The insertion modes inside a table row and its cells.
extension HTMLTreeBuilder {
  /// https://html.spec.whatwg.org/multipage/parsing.html#parsing-main-intr
  mutating func processInRow(_ token: TreeToken) {
    switch token {
    case .endTag(let name):
      processInRowEndTag(name, token: token)
    case .startTag(let tag):
      processInRowStartTag(tag, token: token)
    default:
      processInTable(token)
    }
  }

  private mutating func processInRowStartTag(_ tag: StartTag, token: TreeToken) {
    switch tag.name {
    case "caption", "col", "colgroup", "tbody", "tfoot", "thead", "tr":
      if closeRow() {
        process(token, using: mode)
      }
    case "td", "th":
      clearStackBackToTableRowContext()
      insertHTMLElement(for: tag)
      mode = .inCell
      insertFormattingMarker()
    default:
      processInTable(token)
    }
  }

  private mutating func processInRowEndTag(_ name: String, token: TreeToken) {
    switch name {
    case "body", "caption", "col", "colgroup", "html", "td", "th":
      parseError()
    case "table":
      if closeRow() {
        process(token, using: mode)
      }
    case "tbody", "tfoot", "thead":
      guard hasInScope(name, .table) else {
        parseError()
        return
      }
      guard hasInScope("tr", .table) else { return }
      clearStackBackToTableRowContext()
      popCurrentNode()
      reprocess(token, in: .inTableBody)
    case "tr":
      _ = closeRow()
    default:
      processInTable(token)
    }
  }

  /// Closes the row and switches to "in table body". Returns `false` when there is no `tr`
  /// in table scope and the token is to be ignored.
  private mutating func closeRow() -> Bool {
    guard hasInScope("tr", .table) else {
      parseError()
      return false
    }
    clearStackBackToTableRowContext()
    popCurrentNode()
    mode = .inTableBody
    return true
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#clear-the-stack-back-to-a-table-row-context
  private mutating func clearStackBackToTableRowContext() {
    clearStackBack(to: ["html", "template", "tr"])
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#parsing-main-intd
  mutating func processInCell(_ token: TreeToken) {
    switch token {
    case .endTag(let name):
      processInCellEndTag(name, token: token)
    case .startTag(let tag) where ElementNames.tableStructure.contains(tag.name):
      closeCell()
      process(token, using: mode)
    default:
      processInBody(token)
    }
  }

  private mutating func processInCellEndTag(_ name: String, token: TreeToken) {
    switch name {
    case "body", "caption", "col", "colgroup", "html":
      parseError()
    case "table", "tbody", "tfoot", "thead", "tr":
      guard hasInScope(name, .table) else {
        parseError()
        return
      }
      closeCell()
      process(token, using: mode)
    case "td", "th":
      guard hasInScope(name, .table) else {
        parseError()
        return
      }
      generateImpliedEndTags()
      if !currentNodeIsHTML(name) {
        parseError()
      }
      popUntilPopped(name)
      clearActiveFormattingElementsToLastMarker()
      mode = .inRow
    default:
      processInBody(token)
    }
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#close-the-cell
  private mutating func closeCell() {
    generateImpliedEndTags()
    if !currentNodeIsHTML(oneOf: ["td", "th"]) {
      parseError()
    }
    popUntilPopped(oneOf: ["td", "th"])
    clearActiveFormattingElementsToLastMarker()
    mode = .inRow
  }
}
