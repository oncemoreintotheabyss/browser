// The end tags of the "in body" insertion mode
// (https://html.spec.whatwg.org/multipage/parsing.html#parsing-main-inbody).
extension HTMLTreeBuilder {
  mutating func processInBodyEndTag(_ name: String, token: TreeToken) {
    switch name {
    case "body":
      if closeBody() {
        mode = .afterBody
      }
    case "html":
      if closeBody() {
        reprocess(token, in: .afterBody)
      }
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
}
