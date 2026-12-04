extension DOMTree {
  /// Creates a processing instruction, as
  /// `Document.createProcessingInstruction()` does.
  ///
  /// Throws `invalidCharacter` when `target` is not an XML `Name` or `data`
  /// contains `?>`.
  ///
  /// https://dom.spec.whatwg.org/#create-a-processing-instruction-node
  public mutating func createProcessingInstruction(
    target: String,
    data: String,
    in document: NodeID
  ) throws(DOMError) -> NodeID {
    guard NameValidation.isXMLName(target) else { throw .invalidCharacter }
    guard !data.contains("?>") else { throw .invalidCharacter }
    return addProcessingInstruction(target: target, data: data, document: document)
  }

  /// Creates a processing instruction without checking its target or data, as
  /// a parser does.
  ///
  /// https://dom.spec.whatwg.org/#concept-pi-target
  public mutating func createProcessingInstruction(
    uncheckedTarget target: String,
    data: String,
    in document: NodeID
  ) -> NodeID {
    addProcessingInstruction(target: target, data: data, document: document)
  }

  /// The target of the processing instruction `node`, or nil when it is not a
  /// processing instruction.
  ///
  /// https://dom.spec.whatwg.org/#concept-pi-target
  public func target(of node: NodeID) -> String? {
    processingInstructionTargets[checkedRow(of: node)]
  }

  /// Adds a row for a new processing instruction without checking anything.
  mutating func addProcessingInstruction(
    target: String,
    data: String,
    document: NodeID
  ) -> NodeID {
    let node = addCharacterData(kind: .processingInstruction, data: data, document: document)
    processingInstructionTargets[node.row] = target
    return node
  }
}
