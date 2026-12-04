extension HTMLTreeBuilder {
  /// https://html.spec.whatwg.org/multipage/parsing.html#parsing-main-incdata
  mutating func processText(_ token: TreeToken) {
    switch token {
    case .character(let scalar):
      insertCharacter(scalar)
    case .endOfFile:
      // A script cut off by the end of the input never runs, so no `runScript` for it.
      parseError()
      popCurrentNode()
      reprocess(token, in: originalMode)
    case .endTag(let name) where name == "script":
      processScriptEndTag()
    case .endTag:
      popCurrentNode()
      mode = originalMode
    default:
      // The tokenizer produces nothing else in the states the "text" mode puts it in.
      break
    }
  }

  /// The `</script>` end tag. Preparing and running the script, the insertion point, and the
  /// script nesting level are the consumer's: `runScript` is where it does all that, and
  /// because it is the last event of this token the tokenizer has not read past the end tag.
  private mutating func processScriptEndTag() {
    guard let script = currentNode else { return }
    popCurrentNode()
    mode = originalMode
    emit(.runScript(script.id))
  }
}
