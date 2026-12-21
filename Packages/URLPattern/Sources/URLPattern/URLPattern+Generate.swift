/// The proposed `URLPattern.prototype.generate()`, which is not in the
/// standard: whatwg/urlpattern issue 73
/// (https://github.com/whatwg/urlpattern/issues/73), as Chromium implements
/// it (liburlpattern's `Pattern::Generate`), and as web-platform-tests'
/// `urlpattern-generate.tentative.any.js` checks it.
extension URLPattern {
  /// `component`'s pattern with each named segment wildcard replaced by its
  /// value in `groups`, encoded as the component is. Throws for a pattern
  /// with a modifier, a full wildcard, a regexp group, or an unnamed group;
  /// for a group with no value; and for a value that does not encode, or
  /// whose encoding holds the component's delimiter.
  public func generate(
    _ component: Component,
    groups: [String: String]
  ) throws(URLPatternError) -> String {
    let compiled = compiled(component)
    var result = ""
    for part in compiled.parts {
      guard part.modifier == .none else {
        throw URLPatternError("Patterns with modifiers are not supported.")
      }
      switch part.kind {
      case .fixedText:
        result += part.value
      case .segmentWildcard:
        result += try Self.generate(part, groups: groups, in: compiled)
      case .fullWildcard, .regexp:
        throw URLPatternError("Patterns with full wildcards or regexp groups are not supported.")
      }
    }
    return result
  }

  /// A named segment wildcard's value from `groups`, encoded, between the
  /// part's prefix and suffix.
  private static func generate(
    _ part: PatternPart,
    groups: [String: String],
    in component: URLPatternComponent
  ) throws(URLPatternError) -> String {
    guard part.hasCustomName else {
      throw URLPatternError("Segment wildcards with numeric names are not supported.")
    }
    guard let value = groups[part.name] else {
      throw URLPatternError("No value for the group \"\(part.name)\".")
    }
    let encoded = try component.encoding.encode(value)
    let delimiter = component.options.delimiterCodePoint
    if let scalar = delimiter.unicodeScalars.first, encoded.unicodeScalars.contains(scalar) {
      throw URLPatternError("\"\(encoded)\" holds the delimiter \"\(delimiter)\".")
    }
    return part.prefix + encoded + part.suffix
  }
}
