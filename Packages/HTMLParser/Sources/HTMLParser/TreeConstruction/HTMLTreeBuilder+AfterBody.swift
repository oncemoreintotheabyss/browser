extension HTMLTreeBuilder {
  /// https://html.spec.whatwg.org/multipage/parsing.html#parsing-main-afterbody
  mutating func processAfterBody(_ token: TreeToken) {
    switch token {
    case .character(let scalar) where scalar.isTreeConstructionWhitespace:
      processInBody(token)
    case .comment(let data):
      insertComment(data, at: insertionPointInRootElement)
    case .doctype:
      parseError()
    case .endOfFile:
      stopParsing()
    case .endTag(let name) where name == "html":
      if isParsingFragment {
        parseError()
      } else {
        mode = .afterAfterBody
      }
    case .processingInstruction(let target, let data):
      insertProcessingInstruction(target: target, data: data, at: insertionPointInRootElement)
    case .startTag(let tag) where tag.name == "html":
      processInBody(token)
    default:
      parseError()
      reprocess(token, in: .inBody)
    }
  }

  /// The end of the children of the first element on the stack of open elements, the `html`
  /// element.
  private var insertionPointInRootElement: HTMLInsertionPoint {
    HTMLInsertionPoint(parent: openElements.first?.id ?? .document)
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#the-after-after-body-insertion-mode
  mutating func processAfterAfterBody(_ token: TreeToken) {
    switch token {
    case .character(let scalar) where scalar.isTreeConstructionWhitespace:
      processInBody(token)
    case .comment(let data):
      insertComment(data, at: Self.documentInsertionPoint)
    case .doctype:
      processInBody(token)
    case .endOfFile:
      stopParsing()
    case .processingInstruction(let target, let data):
      insertProcessingInstruction(target: target, data: data, at: Self.documentInsertionPoint)
    case .startTag(let tag) where tag.name == "html":
      processInBody(token)
    default:
      parseError()
      reprocess(token, in: .inBody)
    }
  }
}
