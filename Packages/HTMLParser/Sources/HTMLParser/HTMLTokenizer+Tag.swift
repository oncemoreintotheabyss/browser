import Infra

// The states that recognize a tag and read its name.
extension HTMLTokenizer {
  enum TagState: Equatable, Sendable {
    case bogusComment
    case endTagOpen
    case markupDeclarationOpen
    case selfClosingStartTag
    case tagName
    case tagOpen
  }

  mutating func step(_ state: TagState) {
    switch state {
    case .bogusComment: stepBogusComment()
    case .endTagOpen: stepEndTagOpen()
    case .markupDeclarationOpen: stepMarkupDeclarationOpen()
    case .selfClosingStartTag: stepSelfClosingStartTag()
    case .tagName: stepTagName()
    case .tagOpen: stepTagOpen()
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#tag-open-state
  private mutating func stepTagOpen() {
    switch consume() {
    case "!": state = .tag(.markupDeclarationOpen)
    case "/": state = .tag(.endTagOpen)
    case "?":
      temporaryBuffer.removeAll(keepingCapacity: true)
      state = .processingInstruction(.processingInstructionOpen)
    case let scalar? where scalar.isASCIIAlpha:
      tag = TagBuilder()
      startTagOffset = input.currentOffset - 1
      reconsume(in: .tag(.tagName))
    case nil:
      report("eof-before-tag-name")
      emitCharacter("<")
      emitEndOfFile()
    default:
      report("invalid-first-character-of-tag-name")
      emitCharacter("<")
      reconsume(in: .text(.data))
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#end-tag-open-state
  private mutating func stepEndTagOpen() {
    switch consume() {
    case let scalar? where scalar.isASCIIAlpha:
      tag = TagBuilder(isEndTag: true)
      reconsume(in: .tag(.tagName))
    case ">":
      report("missing-end-tag-name")
      state = .text(.data)
    case nil:
      report("eof-before-tag-name")
      emitCharacter("<")
      emitCharacter("/")
      emitEndOfFile()
    default:
      report("invalid-first-character-of-tag-name")
      comment = ""
      reconsume(in: .tag(.bogusComment))
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#tag-name-state
  private mutating func stepTagName() {
    switch consume() {
    case "\t", "\n", "\u{C}", " ": state = .attribute(.beforeAttributeName)
    case "/": state = .tag(.selfClosingStartTag)
    case ">":
      state = .text(.data)
      emitCurrentTag()
    case "\0":
      report("unexpected-null-character")
      tag.name.unicodeScalars.append(.replacementCharacter)
    case nil:
      report("eof-in-tag")
      emitEndOfFile()
    case let scalar?: tag.name.unicodeScalars.append(scalar.asciiLowercased)
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#self-closing-start-tag-state
  private mutating func stepSelfClosingStartTag() {
    switch consume() {
    case ">":
      tag.isSelfClosing = true
      state = .text(.data)
      emitCurrentTag()
    case nil:
      report("eof-in-tag")
      emitEndOfFile()
    default:
      report("unexpected-solidus-in-tag")
      reconsume(in: .attribute(.beforeAttributeName))
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#bogus-comment-state
  private mutating func stepBogusComment() {
    switch consume() {
    case ">": emitCurrentComment()
    case nil:
      emit(.comment(comment))
      emitEndOfFile()
    case "\0":
      report("unexpected-null-character")
      comment.unicodeScalars.append(.replacementCharacter)
    case let scalar?: comment.unicodeScalars.append(scalar)
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#markup-declaration-open-state
  private mutating func stepMarkupDeclarationOpen() {
    if input.isNext("--") {
      input.skip(2)
      comment = ""
      state = .comment(.commentStart)
    } else if input.isNext("doctype", ignoringASCIICase: true) {
      input.skip(7)
      state = .doctype(.doctype)
    } else if input.isNext("[CDATA[") {
      input.skip(7)
      openCDATASection()
    } else {
      reportAtNextInputCharacter("incorrectly-opened-comment")
      comment = ""
      state = .tag(.bogusComment)
    }
  }

  private mutating func openCDATASection() {
    if isCDATASectionAllowed {
      state = .text(.cdataSection)
    } else {
      report("cdata-in-html-content")
      comment = "[CDATA["
      state = .tag(.bogusComment)
    }
  }

  /// Emits the current tag token. A start tag becomes the last start tag, which later end
  /// tags in RCDATA, RAWTEXT, and script data are checked against.
  mutating func emitCurrentTag() {
    tag.finishAttribute()
    guard tag.isEndTag else {
      lastStartTagName = tag.name
      emit(
        .startTag(name: tag.name, attributes: tag.attributes, isSelfClosing: tag.isSelfClosing)
      )
      return
    }
    if !tag.attributes.isEmpty {
      report("end-tag-with-attributes")
    }
    if tag.isSelfClosing {
      report("end-tag-with-trailing-solidus")
    }
    emit(.endTag(name: tag.name))
  }
}
