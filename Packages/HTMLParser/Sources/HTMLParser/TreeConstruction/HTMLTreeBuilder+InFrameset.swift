// Framesets: the `<frameset>` start tag in the body, and the insertion modes inside and after
// a frameset.
extension HTMLTreeBuilder {
  /// The `<frameset>` start tag of the "in body" insertion mode: a frameset replaces a body
  /// that has nothing in it yet
  /// (https://html.spec.whatwg.org/multipage/parsing.html#parsing-main-inbody).
  mutating func processInBodyFramesetStartTag(_ tag: StartTag) {
    parseError()
    guard openElements.count > 1, openElements[1].isHTML("body"), isFramesetOK else { return }
    if openElements[1].parent != nil {
      emit(.remove(openElements[1].id))
    }
    while openElements.count > 1 {
      popCurrentNode()
    }
    insertHTMLElement(for: tag)
    mode = .inFrameset
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#parsing-main-inframeset
  mutating func processInFrameset(_ token: TreeToken) {
    switch token {
    case .character(let scalar) where scalar.isTreeConstructionWhitespace:
      insertCharacter(scalar)
    case .comment(let data):
      insertComment(data)
    case .endOfFile:
      if openElements.count > 1 {
        parseError()
      }
      stopParsing()
    case .endTag(let name) where name == "frameset":
      processInFramesetEndTag()
    case .processingInstruction(let target, let data):
      insertProcessingInstruction(target: target, data: data)
    case .startTag(let tag):
      processInFramesetStartTag(tag, token: token)
    default:
      parseError()
    }
  }

  private mutating func processInFramesetStartTag(_ tag: StartTag, token: TreeToken) {
    switch tag.name {
    case "frame":
      insertHTMLElement(for: tag)
      popCurrentNode()
      acknowledgeSelfClosingFlag()
    case "frameset":
      insertHTMLElement(for: tag)
    case "html":
      processInBody(token)
    case "noframes":
      processInHead(token)
    default:
      parseError()
    }
  }

  private mutating func processInFramesetEndTag() {
    // Only in the fragment case can the current node be the root `html` element.
    if openElements.count == 1 {
      parseError()
      return
    }
    popCurrentNode()
    if fragmentContext == nil && !currentNodeIsHTML("frameset") {
      mode = .afterFrameset
    }
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#parsing-main-afterframeset
  mutating func processAfterFrameset(_ token: TreeToken) {
    switch token {
    case .character(let scalar) where scalar.isTreeConstructionWhitespace:
      insertCharacter(scalar)
    case .comment(let data):
      insertComment(data)
    case .endOfFile:
      stopParsing()
    case .endTag(let name) where name == "html":
      mode = .afterAfterFrameset
    case .processingInstruction(let target, let data):
      insertProcessingInstruction(target: target, data: data)
    case .startTag(let tag) where tag.name == "html":
      processInBody(token)
    case .startTag(let tag) where tag.name == "noframes":
      processInHead(token)
    default:
      parseError()
    }
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#the-after-after-frameset-insertion-mode
  mutating func processAfterAfterFrameset(_ token: TreeToken) {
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
    case .startTag(let tag) where tag.name == "noframes":
      processInHead(token)
    default:
      parseError()
    }
  }
}
