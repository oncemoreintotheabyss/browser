// More start tags of the "in body" insertion mode: formatting elements, embedded content,
// and elements whose content is text
// (https://html.spec.whatwg.org/multipage/parsing.html#parsing-main-inbody).
extension HTMLTreeBuilder {
  mutating func processInBodyPhrasingStartTag(_ tag: StartTag) {
    switch tag.name {
    case "a":
      processInBodyAnchorStartTag(tag)
    case "applet", "marquee", "object":
      reconstructActiveFormattingElements()
      insertHTMLElement(for: tag)
      insertFormattingMarker()
      isFramesetOK = false
    case "area", "br", "embed", "img", "keygen", "wbr":
      processInBodyVoidStartTag(tag)
    case "b", "big", "code", "em", "font", "i", "s", "small", "strike", "strong", "tt", "u":
      reconstructActiveFormattingElements()
      pushActiveFormattingElement(insertHTMLElement(for: tag))
    case "iframe":
      isFramesetOK = false
      parseTextElement(for: tag, tokenizerState: .rawtext)
    case "image":
      // "Don't ask."
      parseError()
      var image = tag
      image.name = "img"
      processInBodyVoidStartTag(image)
    case "math":
      processInBodyForeignStartTag(tag, namespace: .mathML)
    case "nobr":
      processInBodyNobrStartTag(tag)
    case "noembed":
      parseTextElement(for: tag, tokenizerState: .rawtext)
    case "noscript" where isScriptingEnabled:
      parseTextElement(for: tag, tokenizerState: .rawtext)
    case "param", "source", "track":
      insertHTMLElement(for: tag)
      popCurrentNode()
      acknowledgeSelfClosingFlag()
    case "svg":
      processInBodyForeignStartTag(tag, namespace: .svg)
    case "textarea":
      insertHTMLElement(for: tag)
      shouldIgnoreNextLineFeed = true
      tokenizer.switchState(to: .rcdata)
      originalMode = mode
      isFramesetOK = false
      mode = .text
    case "xmp":
      closeParagraphInButtonScope()
      reconstructActiveFormattingElements()
      isFramesetOK = false
      parseTextElement(for: tag, tokenizerState: .rawtext)
    default:
      processInBodyFormControlStartTag(tag)
    }
  }

  private mutating func processInBodyAnchorStartTag(_ tag: StartTag) {
    if let index = formattingIndex(afterLastMarkerOfElementNamed: "a"),
      case .element(let existing) = activeFormattingElements[index]
    {
      parseError()
      runAdoptionAgency(for: "a")
      if let index = formattingIndex(of: existing.id) {
        activeFormattingElements.remove(at: index)
      }
      removeFromStack(existing.id)
    }
    reconstructActiveFormattingElements()
    pushActiveFormattingElement(insertHTMLElement(for: tag))
  }

  private mutating func processInBodyNobrStartTag(_ tag: StartTag) {
    reconstructActiveFormattingElements()
    if hasInScope("nobr") {
      parseError()
      runAdoptionAgency(for: "nobr")
      reconstructActiveFormattingElements()
    }
    pushActiveFormattingElement(insertHTMLElement(for: tag))
  }

  /// `<math>` and `<svg>`: the start of foreign content.
  private mutating func processInBodyForeignStartTag(_ tag: StartTag, namespace: HTMLNamespace) {
    reconstructActiveFormattingElements()
    insertForeignElement(for: tag, namespace: namespace)
    if tag.isSelfClosing {
      popCurrentNode()
      acknowledgeSelfClosingFlag()
    }
  }

  /// `<area>`, `<br>`, `<embed>`, `<img>`, `<keygen>`, and `<wbr>`.
  mutating func processInBodyVoidStartTag(_ tag: StartTag) {
    reconstructActiveFormattingElements()
    insertHTMLElement(for: tag)
    popCurrentNode()
    acknowledgeSelfClosingFlag()
    isFramesetOK = false
  }
}
