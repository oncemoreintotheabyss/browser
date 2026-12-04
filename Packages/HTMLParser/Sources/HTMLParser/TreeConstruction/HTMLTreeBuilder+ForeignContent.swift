// Foreign content: SVG and MathML inside HTML.
extension HTMLTreeBuilder {
  /// https://html.spec.whatwg.org/multipage/parsing.html#adjusted-current-node
  var adjustedCurrentNode: OpenElement? {
    if let fragmentContext, openElements.count == 1 { return fragmentContext }
    return openElements.last
  }

  /// The condition of the tree construction dispatcher
  /// (https://html.spec.whatwg.org/multipage/parsing.html#tree-construction-dispatcher):
  /// whether `token` is processed by the current insertion mode, and not by the rules for
  /// foreign content.
  func isProcessedByInsertionMode(_ token: TreeToken) -> Bool {
    guard let node = adjustedCurrentNode, node.namespace != .html else { return true }
    switch token {
    case .character:
      return node.isMathMLTextIntegrationPoint || node.isHTMLIntegrationPoint
    case .endOfFile:
      return true
    case .startTag(let tag):
      if node.isMathMLTextIntegrationPoint {
        return tag.name != "mglyph" && tag.name != "malignmark"
      }
      if node.namespace == .mathML && node.localName == "annotation-xml" && tag.name == "svg" {
        return true
      }
      return node.isHTMLIntegrationPoint
    default:
      return false
    }
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#parsing-main-inforeign
  mutating func processInForeignContent(_ token: TreeToken) {
    switch token {
    case .character(let scalar) where scalar == "\0":
      parseError()
      insertCharacter(.replacementCharacter)
    case .character(let scalar):
      insertCharacter(scalar)
      if !scalar.isTreeConstructionWhitespace {
        isFramesetOK = false
      }
    case .comment(let data):
      insertComment(data)
    case .doctype:
      parseError()
    case .endOfFile:
      // The dispatcher never sends the end of the file here.
      process(token, using: mode)
    case .endTag(let name):
      processForeignEndTag(name, token: token)
    case .processingInstruction(let target, let data):
      insertProcessingInstruction(target: target, data: data)
    case .startTag(let tag):
      if Self.breaksOutOfForeignContent(tag) {
        breakOutOfForeignContent(token)
      } else {
        processForeignStartTag(tag)
      }
    }
  }

  private static func breaksOutOfForeignContent(_ tag: StartTag) -> Bool {
    if tag.name == "font" {
      return tag.attributes.contains { ["color", "face", "size"].contains($0.name) }
    }
    return ForeignNames.breakoutStartTags.contains(tag.name)
  }

  /// Pops back to HTML, or to a place where HTML is allowed, and processes the token there.
  private mutating func breakOutOfForeignContent(_ token: TreeToken) {
    parseError()
    while let node = currentNode,
      node.namespace != .html && !node.isMathMLTextIntegrationPoint && !node.isHTMLIntegrationPoint
    {
      popCurrentNode()
    }
    process(token, using: mode)
  }

  /// The "any other start tag" entry.
  private mutating func processForeignStartTag(_ tag: StartTag) {
    guard let namespace = adjustedCurrentNode?.namespace else { return }
    insertForeignElement(for: tag, namespace: namespace)
    guard tag.isSelfClosing else { return }
    acknowledgeSelfClosingFlag()
    if tag.name == "script" && currentNode?.namespace == .svg {
      processSVGScriptEndTag()
    } else {
      popCurrentNode()
    }
  }

  /// Inserts a foreign element for `tag` after adjusting its name and attributes for
  /// `namespace`. Also what `<svg>` and `<math>` do in the "in body" insertion mode.
  @discardableResult
  mutating func insertForeignElement(for tag: StartTag, namespace: HTMLNamespace) -> OpenElement {
    let localName = namespace == .svg ? ForeignNames.svgElements[tag.name] ?? tag.name : tag.name
    return insertElement(
      namespace: namespace,
      localName: localName,
      attributes: tag.attributes.map { ForeignNames.adjusted($0, in: namespace) },
      position: tag.position
    )
  }

  private mutating func processForeignEndTag(_ name: String, token: TreeToken) {
    if name == "br" || name == "p" {
      breakOutOfForeignContent(token)
    } else if name == "script", let node = currentNode, node.namespace == .svg,
      node.localName == "script"
    {
      processSVGScriptEndTag()
    } else {
      processAnyOtherForeignEndTag(name, token: token)
    }
  }

  /// The end of an SVG `script` element. As for an HTML script, running it is the consumer's.
  private mutating func processSVGScriptEndTag() {
    guard let script = currentNode else { return }
    popCurrentNode()
    emit(.runScript(script.id))
  }

  /// The "any other end tag" entry.
  private mutating func processAnyOtherForeignEndTag(_ name: String, token: TreeToken) {
    var index = openElements.count - 1
    if index >= 0 && openElements[index].localName.lowercasedASCII != name {
      parseError()
    }
    while index > 0 {
      let node = openElements[index]
      if node.localName.lowercasedASCII == name {
        popUntilPopped(node.id)
        return
      }
      index -= 1
      if openElements[index].namespace == .html {
        process(token, using: mode)
        return
      }
    }
  }
}
