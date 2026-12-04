// The start tags of the "in body" insertion mode
// (https://html.spec.whatwg.org/multipage/parsing.html#parsing-main-inbody).
//
// There are too many for one function, so they are looked up in three steps: the tags about
// the document and its blocks here, then formatting and embedded content, then form controls
// and the rest.
extension HTMLTreeBuilder {
  mutating func processInBodyStartTag(_ tag: StartTag, token: TreeToken) {
    switch tag.name {
    case "address", "article", "aside", "blockquote", "center", "details", "dialog", "dir", "div",
      "dl", "fieldset", "figcaption", "figure", "footer", "header", "hgroup", "main", "menu", "nav",
      "ol", "p", "search", "section", "summary", "ul":
      closeParagraphInButtonScope()
      insertHTMLElement(for: tag)
    case "base", "basefont", "bgsound", "link", "meta", "noframes", "script", "style", "template",
      "title":
      processInHead(token)
    case "body":
      processInBodyBodyStartTag(tag)
    case "caption", "col", "colgroup", "frame", "head", "tbody", "td", "tfoot", "th", "thead", "tr":
      parseError()
    case "dd", "dt":
      processInBodyListItemStartTag(tag, closing: ["dd", "dt"])
    case "form":
      processInBodyFormStartTag(tag)
    case "frameset":
      processInBodyFramesetStartTag(tag)
    case "h1", "h2", "h3", "h4", "h5", "h6":
      processInBodyHeadingStartTag(tag)
    case "html":
      processInBodyHTMLStartTag(tag)
    case "li":
      processInBodyListItemStartTag(tag, closing: ["li"])
    case "listing", "pre":
      closeParagraphInButtonScope()
      insertHTMLElement(for: tag)
      shouldIgnoreNextLineFeed = true
      isFramesetOK = false
    case "plaintext":
      closeParagraphInButtonScope()
      insertHTMLElement(for: tag)
      tokenizer.switchState(to: .plaintext)
    case "table":
      if documentMode != .quirks {
        closeParagraphInButtonScope()
      }
      insertHTMLElement(for: tag)
      isFramesetOK = false
      mode = .inTable
    default:
      processInBodyPhrasingStartTag(tag)
    }
  }

  private mutating func processInBodyHTMLStartTag(_ tag: StartTag) {
    parseError()
    if hasOpenHTMLElement("template") { return }
    addMissingAttributes(of: tag, toElementAt: 0)
  }

  private mutating func processInBodyBodyStartTag(_ tag: StartTag) {
    parseError()
    guard openElements.count > 1, openElements[1].isHTML("body") else { return }
    if hasOpenHTMLElement("template") { return }
    isFramesetOK = false
    addMissingAttributes(of: tag, toElementAt: 1)
  }

  private mutating func processInBodyHeadingStartTag(_ tag: StartTag) {
    closeParagraphInButtonScope()
    if currentNodeIsHTML(oneOf: ElementNames.headings) {
      parseError()
      popCurrentNode()
    }
    insertHTMLElement(for: tag)
  }

  private mutating func processInBodyFormStartTag(_ tag: StartTag) {
    if formElementID != nil && !isParsingTemplateContents {
      parseError()
      return
    }
    closeParagraphInButtonScope()
    let form = insertHTMLElement(for: tag)
    if !isParsingTemplateContents {
      formElementID = form.id
    }
  }

  /// `<li>`, and `<dd>` and `<dt>`: a new item closes an open item of the names in `closing`.
  private mutating func processInBodyListItemStartTag(_ tag: StartTag, closing: Set<String>) {
    isFramesetOK = false
    for node in openElements.reversed() {
      if node.isHTML(oneOf: closing) {
        generateImpliedEndTags(except: node.localName)
        if !currentNodeIsHTML(node.localName) {
          parseError()
        }
        popUntilPopped(node.localName)
        break
      }
      if node.isSpecial && !node.isHTML(oneOf: ElementNames.transparentToListItems) { break }
    }
    closeParagraphInButtonScope()
    insertHTMLElement(for: tag)
  }

  /// "If the stack of open elements has a p element in button scope, then close a p element."
  mutating func closeParagraphInButtonScope() {
    if hasInScope("p", .button) {
      closeParagraph()
    }
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#close-a-p-element
  mutating func closeParagraph() {
    generateImpliedEndTags(except: "p")
    if !currentNodeIsHTML("p") {
      parseError()
    }
    popUntilPopped("p")
  }
}
