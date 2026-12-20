import Infra

// The states that read a processing instruction, from just after `<?` to its end.
extension HTMLTokenizer {
  enum ProcessingInstructionState: Equatable, Sendable {
    case afterProcessingInstructionTarget
    case processingInstructionData
    case processingInstructionOpen
    case processingInstructionQuestionable
    case processingInstructionTarget
  }

  mutating func step(_ state: ProcessingInstructionState) {
    switch state {
    case .afterProcessingInstructionTarget: stepAfterProcessingInstructionTarget()
    case .processingInstructionData: stepProcessingInstructionData()
    case .processingInstructionOpen: stepProcessingInstructionOpen()
    case .processingInstructionQuestionable: stepProcessingInstructionQuestionable()
    case .processingInstructionTarget: stepProcessingInstructionTarget()
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#processing-instruction-open-state
  private mutating func stepProcessingInstructionOpen() {
    switch consume() {
    case let scalar? where scalar.isASCIIAlpha || scalar == "_":
      reconsume(in: .processingInstruction(.processingInstructionTarget))
    case nil: emitEndOfFileInProcessingInstruction()
    default:
      report("invalid-first-character-of-processing-instruction-target")
      convertTemporaryBufferToComment()
      reconsume(in: .tag(.bogusComment))
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#processing-instruction-target-state
  private mutating func stepProcessingInstructionTarget() {
    switch consume() {
    case "\t", "\n", "\u{C}", " ", "?", ">": finishProcessingInstructionTarget()
    case let scalar? where scalar.isASCIIAlphanumeric || scalar == "-" || scalar == "_":
      temporaryBuffer.append(scalar)
    case nil: emitEndOfFileInProcessingInstruction()
    default:
      report("invalid-processing-instruction-target")
      convertTemporaryBufferToComment()
      reconsume(in: .tag(.bogusComment))
    }
  }

  private mutating func finishProcessingInstructionTarget() {
    var target = ""
    target.unicodeScalars.append(contentsOf: temporaryBuffer)
    let lowercasedTarget = target.lowercased()
    if lowercasedTarget == "xml" || lowercasedTarget == "xml-stylesheet" {
      report("disallowed-processing-instruction-target")
      convertTemporaryBufferToComment()
      reconsume(in: .tag(.bogusComment))
    } else {
      processingInstructionTarget = target
      processingInstructionData = ""
      reconsume(in: .processingInstruction(.afterProcessingInstructionTarget))
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#after-processing-instruction-target-state
  private mutating func stepAfterProcessingInstructionTarget() {
    switch consume() {
    case "\t", "\n", "\u{C}", " ": break
    default: reconsume(in: .processingInstruction(.processingInstructionData))
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#processing-instruction-data-state
  private mutating func stepProcessingInstructionData() {
    switch consume() {
    case "?": state = .processingInstruction(.processingInstructionQuestionable)
    case ">": emitCurrentProcessingInstruction()
    case nil: emitEndOfFileInProcessingInstruction()
    case let scalar?: processingInstructionData.unicodeScalars.append(scalar)
    }
  }

  // https://html.spec.whatwg.org/multipage/parsing.html#processing-instruction-questionable-state
  private mutating func stepProcessingInstructionQuestionable() {
    switch consume() {
    case ">": emitCurrentProcessingInstruction()
    case nil: emitEndOfFileInProcessingInstruction()
    default:
      processingInstructionData.unicodeScalars.append("?")
      reconsume(in: .processingInstruction(.processingInstructionData))
    }
  }

  /// "Switch to the data state. Emit the current processing instruction token."
  private mutating func emitCurrentProcessingInstruction() {
    state = .text(.data)
    emit(
      .processingInstruction(
        target: processingInstructionTarget,
        data: processingInstructionData
      )
    )
  }

  /// "This is an eof-in-processing-instruction parse error. Emit an end-of-file token."
  private mutating func emitEndOfFileInProcessingInstruction() {
    report("eof-in-processing-instruction")
    emitEndOfFile()
  }

  /// "Convert the temporary buffer to a comment": a processing instruction with an invalid
  /// target is read as a bogus comment instead, starting with the `?`.
  private mutating func convertTemporaryBufferToComment() {
    comment = "?"
    comment.unicodeScalars.append(contentsOf: temporaryBuffer)
  }
}
