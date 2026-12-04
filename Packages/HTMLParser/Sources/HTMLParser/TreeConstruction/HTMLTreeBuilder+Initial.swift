extension HTMLTreeBuilder {
  /// https://html.spec.whatwg.org/multipage/parsing.html#the-initial-insertion-mode
  mutating func processInitial(_ token: TreeToken) {
    switch token {
    case .character(let scalar) where scalar.isTreeConstructionWhitespace:
      break
    case .comment(let data):
      insertComment(data, at: Self.documentInsertionPoint)
    case .doctype(let doctype):
      processInitialDoctype(doctype)
    case .processingInstruction(let target, let data):
      insertProcessingInstruction(target: target, data: data, at: Self.documentInsertionPoint)
    default:
      // An iframe srcdoc document needs no DOCTYPE and is never in quirks mode.
      if !isIframeSrcdoc {
        parseError()
        setDocumentMode(.quirks)
      }
      reprocess(token, in: .beforeHTML)
    }
  }

  private mutating func processInitialDoctype(_ doctype: HTMLDoctype) {
    let hasLegacySystemIdentifier =
      doctype.systemIdentifier != nil && doctype.systemIdentifier != "about:legacy-compat"
    if doctype.name != "html" || doctype.publicIdentifier != nil || hasLegacySystemIdentifier {
      parseError()
    }
    let event = HTMLTreeEvent.insertDocumentType(
      name: doctype.name ?? "",
      publicIdentifier: doctype.publicIdentifier ?? "",
      systemIdentifier: doctype.systemIdentifier ?? ""
    )
    emit(event)
    if !isIframeSrcdoc {
      setDocumentMode(DoctypeQuirks.documentMode(for: doctype))
    }
    mode = .beforeHTML
  }

  /// Puts the document in `mode`. No-quirks is what a document starts in, so it is not
  /// announced.
  private mutating func setDocumentMode(_ mode: HTMLDocumentMode) {
    documentMode = mode
    if mode != .noQuirks {
      emit(.setDocumentMode(mode))
    }
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#the-before-html-insertion-mode
  mutating func processBeforeHTML(_ token: TreeToken) {
    switch token {
    case .character(let scalar) where scalar.isTreeConstructionWhitespace:
      break
    case .comment(let data):
      insertComment(data, at: Self.documentInsertionPoint)
    case .doctype:
      parseError()
    case .endTag(let name) where !["body", "br", "head", "html"].contains(name):
      parseError()
    case .processingInstruction(let target, let data):
      insertProcessingInstruction(target: target, data: data, at: Self.documentInsertionPoint)
    case .startTag(let tag) where tag.name == "html":
      let attributes = tag.attributes.map { HTMLTreeAttribute(localName: $0.name, value: $0.value) }
      let element = createElement(
        localName: "html",
        attributes: attributes,
        position: tag.position
      )
      insertAndPush(element, at: Self.documentInsertionPoint)
      mode = .beforeHead
    default:
      insertAndPush(createElement(localName: "html"), at: Self.documentInsertionPoint)
      reprocess(token, in: .beforeHead)
    }
  }

  /// https://html.spec.whatwg.org/multipage/parsing.html#the-before-head-insertion-mode
  mutating func processBeforeHead(_ token: TreeToken) {
    switch token {
    case .character(let scalar) where scalar.isTreeConstructionWhitespace:
      break
    case .comment(let data):
      insertComment(data)
    case .doctype:
      parseError()
    case .endTag(let name) where !["body", "br", "head", "html"].contains(name):
      parseError()
    case .processingInstruction(let target, let data):
      insertProcessingInstruction(target: target, data: data)
    case .startTag(let tag) where tag.name == "head":
      headElement = insertHTMLElement(for: tag)
      mode = .inHead
    case .startTag(let tag) where tag.name == "html":
      processInBody(token)
    default:
      headElement = insertHTMLElement(named: "head")
      reprocess(token, in: .inHead)
    }
  }
}
