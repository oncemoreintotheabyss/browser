/// What `get()` returns, and the configuration a parser sanitizes with.
extension SanitizerConfig {
  /// The configuration with its lists sorted, as `get()` returns it: by "compare sanitizer
  /// items", and processing instructions by target, each by code units.
  ///
  /// https://html.spec.whatwg.org/#dom-sanitizer-get
  public var sortedForGet: SanitizerConfig {
    var config = self
    let sortNames = { (names: [SanitizerName]) in names.sorted(by: SanitizerName.sortsBefore) }
    if let elements {
      config.elements = elements.map { element in
        var element = element
        element.attributes = element.attributes.map(sortNames)
        element.removeAttributes = element.removeAttributes.map(sortNames)
        return element
      }
      .sorted { SanitizerName.sortsBefore($0.name, $1.name) }
    } else {
      config.removeElements = removeElements.map(sortNames)
    }
    config.replaceWithChildrenElements = replaceWithChildrenElements.map(sortNames)
    let sortTargets = { (targets: [String]) in targets.sorted { $0.isCodeUnitLessThan($1) } }
    if let processingInstructions {
      config.processingInstructions = sortTargets(processingInstructions)
    } else {
      config.removeProcessingInstructions = removeProcessingInstructions.map(sortTargets)
    }
    if let attributes {
      config.attributes = sortNames(attributes)
    } else {
      config.removeAttributes = removeAttributes.map(sortNames)
    }
    return config
  }

  /// "Get a sanitizer config from options", once the options have given `input`: a new
  /// configuration made from it with permissive defaults only when not `safe`, with what is
  /// unsafe removed when `safe`. Nil when it is not valid: a `TypeError`.
  ///
  /// The caller handles the options: a `Sanitizer`'s configuration is given as
  /// `SanitizerConfigInput(config)`, the "default" preset as `.builtInSafeDefault`, and no
  /// sanitizer for an unsafe method as no configuration at all.
  ///
  /// https://html.spec.whatwg.org/#get-a-sanitizer-config-from-options
  public static func forParsing(_ input: SanitizerConfigInput, safe: Bool) -> SanitizerConfig? {
    guard var config = SanitizerConfig(configuring: input, permissiveDefaults: !safe) else {
      return nil
    }
    if safe { config.removeUnsafe() }
    return config
  }
}
