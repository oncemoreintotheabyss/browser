extension HTMLTreeBuilder {
  /// https://html.spec.whatwg.org/multipage/parsing.html#parsing-main-inhead
  mutating func processInHead(_ token: TreeToken) {
    switch token {
    case .character(let scalar) where scalar.isTreeConstructionWhitespace:
      insertCharacter(scalar)
    case .comment(let data):
      insertComment(data)
    case .doctype:
      parseError()
    case .endTag(let name):
      processInHeadEndTag(name, token: token)
    case .processingInstruction(let target, let data):
      insertProcessingInstruction(target: target, data: data)
    case .startTag(let tag):
      processInHeadStartTag(tag, token: token)
    default:
      processInHeadAnythingElse(token)
    }
  }

  private mutating func processInHeadStartTag(_ tag: StartTag, token: TreeToken) {
    switch tag.name {
    case "base", "basefont", "bgsound", "link", "meta":
      // Changing the encoding from a `meta` is the consumer's business: it sees the element.
      insertHTMLElement(for: tag)
      popCurrentNode()
      acknowledgeSelfClosingFlag()
    case "head":
      parseError()
    case "html":
      processInBody(token)
    case "noframes", "style":
      parseTextElement(for: tag, tokenizerState: .rawtext)
    case "noscript":
      if isScriptingEnabled {
        parseTextElement(for: tag, tokenizerState: .rawtext)
      } else {
        insertHTMLElement(for: tag)
        mode = .inHeadNoscript
      }
    case "script":
      // The consumer sets the script's parser document and "already started" when it creates
      // the element; the builder only has to read its text.
      parseTextElement(for: tag, tokenizerState: .scriptData)
    case "template":
      processTemplateStartTag(tag)
    case "title":
      parseTextElement(for: tag, tokenizerState: .rcdata)
    default:
      processInHeadAnythingElse(token)
    }
  }

  private mutating func processInHeadEndTag(_ name: String, token: TreeToken) {
    switch name {
    case "body", "br", "html":
      processInHeadAnythingElse(token)
    case "head":
      popCurrentNode()
      mode = .afterHead
    case "template":
      processTemplateEndTag()
    default:
      parseError()
    }
  }

  private mutating func processInHeadAnythingElse(_ token: TreeToken) {
    popCurrentNode()
    reprocess(token, in: .afterHead)
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#parsing-main-inheadnoscript
  mutating func processInHeadNoscript(_ token: TreeToken) {
    switch token {
    case .character(let scalar) where scalar.isTreeConstructionWhitespace:
      processInHead(token)
    case .comment, .processingInstruction:
      processInHead(token)
    case .doctype:
      parseError()
    case .endTag(let name) where name == "noscript":
      popCurrentNode()
      mode = .inHead
    case .endTag(let name) where name != "br":
      parseError()
    case .startTag(let tag):
      processInHeadNoscriptStartTag(tag, token: token)
    default:
      processInHeadNoscriptAnythingElse(token)
    }
  }

  private mutating func processInHeadNoscriptStartTag(_ tag: StartTag, token: TreeToken) {
    switch tag.name {
    case "basefont", "bgsound", "link", "meta", "noframes", "style":
      processInHead(token)
    case "head", "noscript":
      parseError()
    case "html":
      processInBody(token)
    default:
      processInHeadNoscriptAnythingElse(token)
    }
  }

  private mutating func processInHeadNoscriptAnythingElse(_ token: TreeToken) {
    parseError()
    popCurrentNode()
    reprocess(token, in: .inHead)
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#the-after-head-insertion-mode
  mutating func processAfterHead(_ token: TreeToken) {
    switch token {
    case .character(let scalar) where scalar.isTreeConstructionWhitespace:
      insertCharacter(scalar)
    case .comment(let data):
      insertComment(data)
    case .doctype:
      parseError()
    case .endTag(let name) where name == "template":
      processInHead(token)
    case .endTag(let name) where !["body", "br", "html"].contains(name):
      parseError()
    case .processingInstruction(let target, let data):
      insertProcessingInstruction(target: target, data: data)
    case .startTag(let tag):
      processAfterHeadStartTag(tag, token: token)
    default:
      processAfterHeadAnythingElse(token)
    }
  }

  private mutating func processAfterHeadStartTag(_ tag: StartTag, token: TreeToken) {
    switch tag.name {
    case "base", "basefont", "bgsound", "link", "meta", "noframes", "script", "style", "template",
      "title":
      parseError()
      guard let head = headElement else { return }
      openElements.append(head)
      processInHead(token)
      removeFromStack(head.id)
    case "body":
      insertHTMLElement(for: tag)
      isFramesetOK = false
      mode = .inBody
    case "frameset":
      insertHTMLElement(for: tag)
      mode = .inFrameset
    case "head":
      parseError()
    case "html":
      processInBody(token)
    default:
      processAfterHeadAnythingElse(token)
    }
  }

  private mutating func processAfterHeadAnythingElse(_ token: TreeToken) {
    insertHTMLElement(named: "body")
    isFramesetOK = true
    reprocess(token, in: .inBody)
  }
}
