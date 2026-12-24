extension XMLTokenizer {
  /// Starts reading an internal entity's replacement text as content, after its reference
  /// (https://www.w3.org/TR/xml/#included).
  mutating func enterEntity(
    _ name: String, replacementText: String, at start: XMLSourcePosition
  ) throws(XMLSyntaxError) {
    try beginExpansion(of: name, replacementText: replacementText, at: start)
    let reference = entityFrames.first?.reference ?? start
    entityFrames.append(XMLEntityFrame(outerScanner: scanner, reference: reference))
    scanner = XMLScanner(replacementText)
  }

  /// Goes back to the text around the innermost entity, whose replacement text has been read.
  mutating func leaveEntity() throws(XMLSyntaxError) {
    let frame = entityFrames.removeLast()
    generalEntitiesBeingExpanded.removeLast()
    if frame.openElements != 0 {
      throw XMLSyntaxError(code: .entityNotWellFormed, position: frame.reference)
    }
    scanner = frame.outerScanner
  }

  /// Counts an element opened by a start tag in the innermost entity.
  mutating func openElementInEntity() {
    guard !entityFrames.isEmpty else { return }
    entityFrames[entityFrames.count - 1].openElements += 1
  }

  /// Counts an element closed by an end tag in the innermost entity, which must have opened it.
  mutating func closeElementInEntity() throws(XMLSyntaxError) {
    guard let frame = entityFrames.last else { return }
    if frame.openElements == 0 { throw error(.entityNotWellFormed) }
    entityFrames[entityFrames.count - 1].openElements -= 1
  }

  /// Appends an internal entity's replacement text to an attribute value, normalized as
  /// section 3.3.3 says: references in it expanded in turn, white space turned into spaces,
  /// and no `<` (https://www.w3.org/TR/xml/#CleanAttrVals). An error inside it is reported
  /// at the reference.
  mutating func appendAttributeEntity(
    _ name: String, replacementText: String, at start: XMLSourcePosition,
    to value: inout String
  ) throws(XMLSyntaxError) {
    try beginExpansion(of: name, replacementText: replacementText, at: start)
    let outerScanner = scanner
    scanner = XMLScanner(replacementText)
    defer {
      scanner = outerScanner
      generalEntitiesBeingExpanded.removeLast()
    }
    do throws(XMLSyntaxError) {
      while let scalar = scanner.peek() {
        try appendAttributeCharacter(scalar, to: &value)
        try checkLength(of: value, from: tokenStart)
      }
    } catch {
      throw XMLSyntaxError(code: error.code, position: entityFrames.first?.reference ?? start)
    }
  }

  /// Reads one character or reference of an attribute value and appends it, normalized.
  mutating func appendAttributeCharacter(
    _ scalar: Unicode.Scalar, to value: inout String
  ) throws(XMLSyntaxError) {
    switch scalar {
    case "<": throw error(.invalidAttribute)
    case "&": try readAttributeReference(into: &value)
    default:
      let character = try readCharacter()
      value.unicodeScalars.append(XMLCharacterClasses.isWhitespace(character) ? " " : character)
    }
  }

  /// Checks the limits on expanding one more entity, and records it as being expanded.
  private mutating func beginExpansion(
    of name: String, replacementText: String, at start: XMLSourcePosition
  ) throws(XMLSyntaxError) {
    if generalEntitiesBeingExpanded.contains(name) {
      throw error(.recursiveEntity, at: start)
    }
    if generalEntitiesBeingExpanded.count >= limits.entityNesting {
      throw error(.entityNestingTooDeep, at: start)
    }
    entityExpansions += 1
    if entityExpansions > limits.entityExpansions {
      throw error(.tooManyEntityExpansions, at: start)
    }
    if generalEntitiesBeingExpanded.isEmpty { inputReadBeforeExpansion = scanner.position.offset }
    expandedEntityBytes += replacementText.utf8.count
    if expandedEntityBytes > limits.amplificationThreshold,
      expandedEntityBytes > limits.amplificationRatio * max(inputReadBeforeExpansion, 1)
    {
      throw error(.amplificationTooLarge, at: start)
    }
    generalEntitiesBeingExpanded.append(name)
  }
}
