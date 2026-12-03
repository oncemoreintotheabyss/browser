extension HTMLTokenizer {
  /// Every state of the tokenizer's state machine, grouped the way the source files are:
  /// one group of related states per file.
  enum State: Equatable, Sendable {
    case attribute(AttributeState)
    case comment(CommentState)
    case doctype(DoctypeState)
    case doctypeIdentifier(DoctypeIdentifierState)
    case processingInstruction(ProcessingInstructionState)
    case rawText(RawTextState)
    case script(ScriptDataState)
    case tag(TagState)
    case text(TextState)

    /// A state that is not written yet. It discards the rest of the input.
    case unimplemented
  }

  /// Runs the current state once.
  mutating func step() {
    switch state {
    case .attribute(let state): step(state)
    case .comment(let state): step(state)
    case .doctype(let state): step(state)
    case .doctypeIdentifier(let state): step(state)
    case .processingInstruction(let state): step(state)
    case .rawText(let state): step(state)
    case .script(let state): step(state)
    case .tag(let state): step(state)
    case .text(let state): step(state)
    case .unimplemented: stepUnimplemented()
    }
  }

  private mutating func stepUnimplemented() {
    while consume() != nil {}
    emitEndOfFile()
  }
}
