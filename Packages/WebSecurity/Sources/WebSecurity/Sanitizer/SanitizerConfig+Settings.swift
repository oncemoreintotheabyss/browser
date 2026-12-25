/// The `Sanitizer` methods that change a configuration's processing instructions, comments,
/// and `javascript:` URLs, and `removeUnsafe()`, each returning whether it changed the
/// configuration.
extension SanitizerConfig {
  /// `setComments(allow)`.
  ///
  /// https://html.spec.whatwg.org/#dom-sanitizer-setcomments
  public mutating func setComments(_ allow: Bool) -> Bool {
    guard comments != allow else { return false }
    comments = allow
    return true
  }

  /// `setJavascriptURLs(allow)`.
  ///
  /// https://html.spec.whatwg.org/#dom-sanitizer-setjavascripturls
  public mutating func setJavascriptURLs(_ allow: Bool) -> Bool {
    guard javascriptURLs != allow else { return false }
    javascriptURLs = allow
    return true
  }

  /// `allowProcessingInstruction(pi)`, given the instruction's target.
  ///
  /// https://html.spec.whatwg.org/#dom-sanitizer-allowprocessinginstruction
  public mutating func allowProcessingInstruction(_ target: String) -> Bool {
    if let allowed = processingInstructions {
      guard !allowed.contains(target) else { return false }
      processingInstructions = allowed + [target]
      return true
    }
    guard removeProcessingInstructions?.contains(target) == true else { return false }
    removeProcessingInstructions?.removeAll { $0 == target }
    return true
  }

  /// `removeProcessingInstruction(pi)`, given the instruction's target.
  ///
  /// https://html.spec.whatwg.org/#dom-sanitizer-removeprocessinginstruction
  public mutating func removeProcessingInstruction(_ target: String) -> Bool {
    if let allowed = processingInstructions {
      guard allowed.contains(target) else { return false }
      processingInstructions = allowed.filter { $0 != target }
      return true
    }
    if removeProcessingInstructions?.contains(target) == true { return false }
    removeProcessingInstructions = (removeProcessingInstructions ?? []) + [target]
    return true
  }

  /// `removeUnsafe()`: "remove unsafe", which removes the safe baseline's elements, every event
  /// handler content attribute, and `javascript:` URLs.
  ///
  /// https://html.spec.whatwg.org/#remove-unsafe
  @discardableResult
  public mutating func removeUnsafe() -> Bool {
    let removedElements = SanitizerConstants.safeBaselineRemoveElements.map {
      removeElement(SanitizerNameInput($0))
    }
    let removedAttributes = SanitizerConstants.eventHandlerContentAttributes.map {
      removeAttribute(.string($0))
    }
    var result = removedElements.contains(true) || removedAttributes.contains(true)
    if javascriptURLs {
      result = true
      javascriptURLs = false
    }
    return result
  }
}
