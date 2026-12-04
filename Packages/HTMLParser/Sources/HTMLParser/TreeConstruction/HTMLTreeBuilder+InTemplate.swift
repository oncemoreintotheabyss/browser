// Templates: their start and end tags, which the "in head" insertion mode handles, and the
// "in template" insertion mode.
extension HTMLTreeBuilder {
  /// The `<template>` start tag of the "in head" insertion mode
  /// (https://html.spec.whatwg.org/multipage/parsing.html#parsing-main-inhead).
  ///
  /// Declarative shadow roots (`shadowrootmode`) and patching (`for`) are not built, so every
  /// template is inserted as an ordinary template element.
  mutating func processTemplateStartTag(_ tag: StartTag) {
    insertFormattingMarker()
    isFramesetOK = false
    mode = .inTemplate
    templateModes.append(.inTemplate)
    insertHTMLElement(for: tag)
  }

  /// The `</template>` end tag of the "in head" insertion mode.
  mutating func processTemplateEndTag() {
    guard hasOpenHTMLElement("template") else {
      parseError()
      return
    }
    generateAllImpliedEndTagsThoroughly()
    if !currentNodeIsHTML("template") {
      parseError()
    }
    closeTemplate()
  }

  /// The steps the `</template>` end tag and the end of the file inside a template share.
  private mutating func closeTemplate() {
    popUntilPopped("template")
    clearActiveFormattingElementsToLastMarker()
    _ = templateModes.popLast()
    resetInsertionModeAppropriately()
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#parsing-main-intemplate
  mutating func processInTemplate(_ token: TreeToken) {
    switch token {
    case .character, .comment, .doctype, .processingInstruction:
      processInBody(token)
    case .endOfFile:
      processInTemplateEndOfFile(token)
    case .endTag(let name) where name == "template":
      processInHead(token)
    case .endTag:
      parseError()
    case .startTag(let tag):
      processInTemplateStartTag(tag, token: token)
    }
  }

  private mutating func processInTemplateStartTag(_ tag: StartTag, token: TreeToken) {
    switch tag.name {
    case "base", "basefont", "bgsound", "link", "meta", "noframes", "script", "style", "template",
      "title":
      processInHead(token)
    case "caption", "colgroup", "tbody", "tfoot", "thead":
      reprocessInTemplate(token, in: .inTable)
    case "col":
      reprocessInTemplate(token, in: .inColumnGroup)
    case "td", "th":
      reprocessInTemplate(token, in: .inRow)
    case "tr":
      reprocessInTemplate(token, in: .inTableBody)
    default:
      reprocessInTemplate(token, in: .inBody)
    }
  }

  /// Replaces the current template insertion mode with `mode`, switches to it, and
  /// reprocesses the token.
  private mutating func reprocessInTemplate(_ token: TreeToken, in mode: InsertionMode) {
    _ = templateModes.popLast()
    templateModes.append(mode)
    reprocess(token, in: mode)
  }

  private mutating func processInTemplateEndOfFile(_ token: TreeToken) {
    guard hasOpenHTMLElement("template") else {
      stopParsing()
      return
    }
    parseError()
    closeTemplate()
    process(token, using: mode)
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#reset-the-insertion-mode-appropriately
  mutating func resetInsertionModeAppropriately() {
    for (index, element) in openElements.enumerated().reversed() {
      let isLast = index == 0
      let node = isLast ? fragmentContext ?? element : element
      if let mode = insertionMode(afterResettingTo: node, isLast: isLast) {
        self.mode = mode
        return
      }
    }
  }

  /// The insertion mode `node` selects, or `nil` when the search goes on up the stack.
  private func insertionMode(afterResettingTo node: OpenElement, isLast: Bool) -> InsertionMode? {
    guard node.namespace == .html else { return isLast ? .inBody : nil }
    switch node.localName {
    case "body": return .inBody
    case "caption": return .inCaption
    case "colgroup": return .inColumnGroup
    case "frameset": return .inFrameset
    case "head": return isLast ? .inBody : .inHead
    case "html": return headElement == nil ? .beforeHead : .afterHead
    case "table": return .inTable
    case "tbody", "tfoot", "thead": return .inTableBody
    case "td", "th": return isLast ? .inBody : .inCell
    case "template": return templateModes.last ?? .inBody
    case "tr": return .inRow
    default: return isLast ? .inBody : nil
    }
  }
}
