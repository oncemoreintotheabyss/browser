// The states that read a comment, from just after `<!--` to its end.
extension HTMLTokenizer {
  enum CommentState: Equatable, Sendable {
    case comment
    case commentEnd
    case commentEndBang
    case commentEndDash
    case commentLessThanSign
    case commentLessThanSignBang
    case commentLessThanSignBangDash
    case commentLessThanSignBangDashDash
    case commentStart
    case commentStartDash
  }

  mutating func step(_ state: CommentState) {
    switch state {
    case .comment: stepComment()
    case .commentEnd: stepCommentEnd()
    case .commentEndBang: stepCommentEndBang()
    case .commentEndDash: stepCommentEndDash()
    case .commentLessThanSign: stepCommentLessThanSign()
    case .commentLessThanSignBang: stepCommentLessThanSignBang()
    case .commentLessThanSignBangDash: stepCommentLessThanSignBangDash()
    case .commentLessThanSignBangDashDash: stepCommentLessThanSignBangDashDash()
    case .commentStart: stepCommentStart()
    case .commentStartDash: stepCommentStartDash()
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#comment-start-state
  private mutating func stepCommentStart() {
    switch consume() {
    case "-": state = .comment(.commentStartDash)
    case ">":
      report("abrupt-closing-of-empty-comment")
      emitCurrentComment()
    default: reconsume(in: .comment(.comment))
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#comment-start-dash-state
  private mutating func stepCommentStartDash() {
    switch consume() {
    case "-": state = .comment(.commentEnd)
    case ">":
      report("abrupt-closing-of-empty-comment")
      emitCurrentComment()
    case nil: emitCommentAtEndOfFile()
    default:
      comment.unicodeScalars.append("-")
      reconsume(in: .comment(.comment))
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#comment-state
  private mutating func stepComment() {
    switch consume() {
    case "<":
      comment.unicodeScalars.append("<")
      state = .comment(.commentLessThanSign)
    case "-": state = .comment(.commentEndDash)
    case "\0":
      report("unexpected-null-character")
      comment.unicodeScalars.append(.replacementCharacter)
    case nil: emitCommentAtEndOfFile()
    case let scalar?: comment.unicodeScalars.append(scalar)
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#comment-less-than-sign-state
  private mutating func stepCommentLessThanSign() {
    switch consume() {
    case "!":
      comment.unicodeScalars.append("!")
      state = .comment(.commentLessThanSignBang)
    case "<": comment.unicodeScalars.append("<")
    default: reconsume(in: .comment(.comment))
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#comment-less-than-sign-bang-state
  private mutating func stepCommentLessThanSignBang() {
    switch consume() {
    case "-": state = .comment(.commentLessThanSignBangDash)
    default: reconsume(in: .comment(.comment))
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#comment-less-than-sign-bang-dash-state
  private mutating func stepCommentLessThanSignBangDash() {
    switch consume() {
    case "-": state = .comment(.commentLessThanSignBangDashDash)
    default: reconsume(in: .comment(.commentEndDash))
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#comment-less-than-sign-bang-dash-dash-state
  private mutating func stepCommentLessThanSignBangDashDash() {
    switch consume() {
    case ">", nil: reconsume(in: .comment(.commentEnd))
    default:
      report("nested-comment")
      reconsume(in: .comment(.commentEnd))
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#comment-end-dash-state
  private mutating func stepCommentEndDash() {
    switch consume() {
    case "-": state = .comment(.commentEnd)
    case nil: emitCommentAtEndOfFile()
    default:
      comment.unicodeScalars.append("-")
      reconsume(in: .comment(.comment))
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#comment-end-state
  private mutating func stepCommentEnd() {
    switch consume() {
    case ">": emitCurrentComment()
    case "!": state = .comment(.commentEndBang)
    case "-": comment.unicodeScalars.append("-")
    case nil: emitCommentAtEndOfFile()
    default:
      comment += "--"
      reconsume(in: .comment(.comment))
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#comment-end-bang-state
  private mutating func stepCommentEndBang() {
    switch consume() {
    case "-":
      comment += "--!"
      state = .comment(.commentEndDash)
    case ">":
      report("incorrectly-closed-comment")
      emitCurrentComment()
    case nil: emitCommentAtEndOfFile()
    default:
      comment += "--!"
      reconsume(in: .comment(.comment))
    }
  }

  /// "Switch to the data state. Emit the current comment token."
  mutating func emitCurrentComment() {
    state = .text(.data)
    emit(.comment(comment))
  }

  /// "This is an eof-in-comment parse error. Emit the current comment token. Emit an
  /// end-of-file token."
  private mutating func emitCommentAtEndOfFile() {
    report("eof-in-comment")
    emit(.comment(comment))
    emitEndOfFile()
  }
}
