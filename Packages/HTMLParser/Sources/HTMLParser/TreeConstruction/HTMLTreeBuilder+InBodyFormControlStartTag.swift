// The last start tags of the "in body" insertion mode: form controls, ruby, and any other
// start tag (https://html.spec.whatwg.org/multipage/parsing.html#parsing-main-inbody).
extension HTMLTreeBuilder {
  mutating func processInBodyFormControlStartTag(_ tag: StartTag) {
    switch tag.name {
    case "button":
      processInBodyButtonStartTag(tag)
    case "hr":
      processInBodyHorizontalRuleStartTag(tag)
    case "input":
      processInBodyInputStartTag(tag)
    case "optgroup":
      processInBodyOptgroupStartTag(tag)
    case "option":
      processInBodyOptionStartTag(tag)
    case "rb", "rtc":
      processInBodyRubyStartTag(tag, keeping: nil, allowedParents: ["ruby"])
    case "rp", "rt":
      processInBodyRubyStartTag(tag, keeping: "rtc", allowedParents: ["rtc", "ruby"])
    case "select":
      processInBodySelectStartTag(tag)
    default:
      reconstructActiveFormattingElements()
      insertHTMLElement(for: tag)
    }
  }

  private mutating func processInBodyButtonStartTag(_ tag: StartTag) {
    if hasInScope("button") {
      parseError()
      generateImpliedEndTags()
      popUntilPopped("button")
    }
    reconstructActiveFormattingElements()
    insertHTMLElement(for: tag)
    isFramesetOK = false
  }

  private mutating func processInBodyHorizontalRuleStartTag(_ tag: StartTag) {
    closeParagraphInButtonScope()
    if hasInScope("select") {
      generateImpliedEndTags()
      if hasInScope("option") || hasInScope("optgroup") {
        parseError()
      }
    }
    insertHTMLElement(for: tag)
    popCurrentNode()
    acknowledgeSelfClosingFlag()
    isFramesetOK = false
  }

  private mutating func processInBodyInputStartTag(_ tag: StartTag) {
    if fragmentContext?.isHTML("select") == true {
      parseError()
      return
    }
    if hasInScope("select") {
      parseError()
      popUntilPopped("select")
    }
    reconstructActiveFormattingElements()
    insertHTMLElement(for: tag)
    popCurrentNode()
    acknowledgeSelfClosingFlag()
    if tag.attribute(named: "type")?.lowercasedASCII != "hidden" {
      isFramesetOK = false
    }
  }

  private mutating func processInBodySelectStartTag(_ tag: StartTag) {
    if fragmentContext?.isHTML("select") == true {
      parseError()
      return
    }
    if hasInScope("select") {
      parseError()
      popUntilPopped("select")
      return
    }
    reconstructActiveFormattingElements()
    insertHTMLElement(for: tag)
    isFramesetOK = false
  }

  private mutating func processInBodyOptionStartTag(_ tag: StartTag) {
    if hasInScope("select") {
      generateImpliedEndTags(except: "optgroup")
      if hasInScope("option") {
        parseError()
      }
    } else if currentNodeIsHTML("option") {
      popCurrentNode()
    }
    reconstructActiveFormattingElements()
    insertHTMLElement(for: tag)
  }

  private mutating func processInBodyOptgroupStartTag(_ tag: StartTag) {
    if hasInScope("select") {
      generateImpliedEndTags()
      if hasInScope("option") || hasInScope("optgroup") {
        parseError()
      }
    } else if currentNodeIsHTML("option") {
      popCurrentNode()
    }
    reconstructActiveFormattingElements()
    insertHTMLElement(for: tag)
  }

  /// `<rb>` and `<rtc>`, which close everything up to the `ruby`, and `<rp>` and `<rt>`,
  /// which leave an `rtc` open.
  private mutating func processInBodyRubyStartTag(
    _ tag: StartTag,
    keeping excluded: String?,
    allowedParents: Set<String>
  ) {
    if hasInScope("ruby") {
      generateImpliedEndTags(except: excluded)
      if !currentNodeIsHTML(oneOf: allowedParents) {
        parseError()
      }
    }
    insertHTMLElement(for: tag)
  }
}
