// The end tags of the "in body" insertion mode
// (https://html.spec.whatwg.org/multipage/parsing.html#parsing-main-inbody).
extension HTMLTreeBuilder {
  mutating func processInBodyEndTag(_ name: String, token: TreeToken) {
    switch name {
    case "a", "b", "big", "code", "em", "font", "i", "nobr", "s", "small", "strike", "strong",
      "tt", "u":
      runAdoptionAgency(for: name)
    case "address", "article", "aside", "blockquote", "button", "center", "details", "dialog",
      "dir", "div", "dl", "fieldset", "figcaption", "figure", "footer", "header", "hgroup",
      "listing", "main", "menu", "nav", "ol", "pre", "search", "section", "select", "summary",
      "ul":
      closeElement(name, in: .regular)
    case "applet", "marquee", "object":
      if closeElement(name, in: .regular) {
        clearActiveFormattingElementsToLastMarker()
      }
    case "body":
      if closeBody() {
        mode = .afterBody
      }
    case "br":
      parseError()
      processInBodyVoidStartTag(StartTag(name: "br"))
    case "dd", "dt":
      closeElement(name, in: .regular, keepingImpliedEndTagFor: name)
    case "form":
      processInBodyFormEndTag()
    case "h1", "h2", "h3", "h4", "h5", "h6":
      processInBodyHeadingEndTag(name)
    case "html":
      if closeBody() {
        reprocess(token, in: .afterBody)
      }
    case "li":
      closeElement(name, in: .listItem, keepingImpliedEndTagFor: name)
    case "p":
      if !hasInScope("p", .button) {
        parseError()
        insertHTMLElement(named: "p")
      }
      closeParagraph()
    case "template":
      processInHead(token)
    default:
      processAnyOtherEndTagInBody(name)
    }
  }

  /// What `</body>` and `</html>` share. Returns `false` when the token is to be ignored.
  private mutating func closeBody() -> Bool {
    guard hasInScope("body") else {
      parseError()
      return false
    }
    reportElementsLeftOpenAtEndOfBody()
    return true
  }

  /// The steps most end tags share: if an HTML element called `name` is in `scope`, generate
  /// implied end tags and pop up to and including it. Returns `false` when the token is
  /// ignored because there is no such element.
  @discardableResult
  private mutating func closeElement(
    _ name: String,
    in scope: ElementScope,
    keepingImpliedEndTagFor excluded: String? = nil
  ) -> Bool {
    guard hasInScope(name, scope) else {
      parseError()
      return false
    }
    generateImpliedEndTags(except: excluded)
    if !currentNodeIsHTML(name) {
      parseError()
    }
    popUntilPopped(name)
    return true
  }

  private mutating func processInBodyHeadingEndTag(_ name: String) {
    guard hasInScope(oneOf: ElementNames.headings) else {
      parseError()
      return
    }
    generateImpliedEndTags()
    if !currentNodeIsHTML(name) {
      parseError()
    }
    popUntilPopped(oneOf: ElementNames.headings)
  }

  private mutating func processInBodyFormEndTag() {
    if isParsingTemplateContents {
      closeElement("form", in: .regular)
      return
    }
    let form = formElementID
    formElementID = nil
    guard let form, hasElementInScope(where: { $0.id == form }) else {
      parseError()
      return
    }
    generateImpliedEndTags()
    if currentNode?.id != form {
      parseError()
    }
    removeFromStack(form)
  }
}
