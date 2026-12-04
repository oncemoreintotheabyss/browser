// The start tags of the "in body" insertion mode
// (https://html.spec.whatwg.org/multipage/parsing.html#parsing-main-inbody).
extension HTMLTreeBuilder {
  mutating func processInBodyStartTag(_ tag: StartTag, token: TreeToken) {
    switch tag.name {
    case "base", "basefont", "bgsound", "link", "meta", "noframes", "script", "style", "title":
      processInHead(token)
    case "body":
      processInBodyBodyStartTag(tag)
    case "html":
      processInBodyHTMLStartTag(tag)
    default:
      insertHTMLElement(for: tag)
    }
  }

  private mutating func processInBodyHTMLStartTag(_ tag: StartTag) {
    parseError()
    addMissingAttributes(of: tag, toElementAt: 0)
  }

  private mutating func processInBodyBodyStartTag(_ tag: StartTag) {
    parseError()
    guard openElements.count > 1, openElements[1].isHTML("body") else { return }
    isFramesetOK = false
    addMissingAttributes(of: tag, toElementAt: 1)
  }
}
